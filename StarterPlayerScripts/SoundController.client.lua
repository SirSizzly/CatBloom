-- SoundController.client.lua (StarterPlayerScripts)
-- Background music and small sound effects.
--
-- Every sound is listed in the SOUNDS and MUSIC tables below, so swapping a
-- track or an effect is a one line change. An id of 0 means "no sound yet".
-- The Settings screen controls the two volume groups made here: Music and SFX.
--
-- Other client scripts play an effect with:
--   if _G.CatBloomSound then _G.CatBloomSound.Play("plant") end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Dreamy lo-fi from the free music on the Creator Store, one short playlist
-- per area. The music fades from one playlist to the next as the player
-- moves around. Tracks were chosen by title and length, so listen to each
-- and swap any that do not fit. An area with no tracks stays quiet.
local MUSIC = {
	street = {
		"rbxassetid://89402602954424",    -- Pastel Corner Life
		"rbxassetid://9046863579",        -- City Lights
	},
	plaza = {
		"rbxassetid://140722099430139",   -- Morning
		"rbxassetid://9046863253",        -- Poolside
	},
	garden = {
		"rbxassetid://103242337793681",   -- The Morning Feels Like Magic
		"rbxassetid://127192096430283",   -- Dreamy Synthesizer Loop
	},
	shop = {
		"rbxassetid://104785908097156",   -- Cute Cat Walk
	},
	museum = {
		"rbxassetid://9046864489",        -- Violet Clouds
		"rbxassetid://9046862941",        -- Sunset Chill (Bed Version)
	},
	home = {
		"rbxassetid://140453344966932",   -- Silent mornings
	},
	night = {
		"rbxassetid://139953457093910",   -- Zzz
	},
}
local MUSIC_VOLUME = 0.28
local FADE_TIME = 2.5                -- Seconds to fade between areas
local SETTLE_TIME = 2                -- Stay this long in a new area before the music follows

-- Built in Roblox sounds are used where possible because they always load
local SOUNDS = {
	click = { id = "rbxasset://sounds/clickfast.wav", volume = 0.25 },
	plant = { id = "rbxassetid://9114083746", volume = 0.5 },          -- Dirt dig (Pro Sound Effects)
	water = { id = "rbxassetid://9126175714", volume = 0.45 },         -- Water trickle (Pro Sound Effects)
	harvest = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.3, pitch = 1.25 },
	reward = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.35, pitch = 1.6 },
	butterfly = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.3, pitch = 1.9 },
	cat = { id = 0, volume = 0.5 },                                     -- A soft meow belongs here
}

------------------------------------------------------------------------
-- Volume groups
------------------------------------------------------------------------

local function group(name)
	local existing = SoundService:FindFirstChild(name)
	if existing and existing:IsA("SoundGroup") then
		return existing
	end
	local made = Instance.new("SoundGroup")
	made.Name = name
	made.Volume = 0.8
	made.Parent = SoundService
	return made
end

local musicGroup = group("Music")
local sfxGroup = group("SFX")

-- Start at the volumes the player saved
task.spawn(function()
	local remote = Remotes:WaitForChild("GetPlayerData", 15)
	if not remote then
		return
	end
	local ok, data = pcall(function()
		return remote:InvokeServer()
	end)
	local saved = ok and type(data) == "table" and data.settings
	if type(saved) == "table" then
		if type(saved.musicVolume) == "number" then
			musicGroup.Volume = math.clamp(saved.musicVolume / 100, 0, 1)
		end
		if type(saved.sfxVolume) == "number" then
			sfxGroup.Volume = math.clamp(saved.sfxVolume / 100, 0, 1)
		end
	end
end)

------------------------------------------------------------------------
-- Effects
------------------------------------------------------------------------

local effects = {}
for name, info in pairs(SOUNDS) do
	if info.id ~= 0 and info.id ~= "" then
		local sound = Instance.new("Sound")
		sound.Name = "Sfx_" .. name
		sound.SoundId = info.id
		sound.Volume = info.volume or 0.4
		sound.PlaybackSpeed = info.pitch or 1
		sound.SoundGroup = sfxGroup
		sound.Parent = SoundService
		effects[name] = sound
	end
end

local lastPlayed = {}
local function play(name)
	local sound = effects[name]
	if not sound then
		return
	end
	-- The same effect never stacks on itself within a tenth of a second
	local now = os.clock()
	if lastPlayed[name] and now - lastPlayed[name] < 0.1 then
		return
	end
	lastPlayed[name] = now
	sound:Play()
end

_G.CatBloomSound = { Play = play }

-- A soft click for every button in the menus
local function hookButton(item)
	if item:IsA("GuiButton") then
		item.Activated:Connect(function()
			play("click")
		end)
	end
end
for _, item in ipairs(playerGui:GetDescendants()) do
	hookButton(item)
end
playerGui.DescendantAdded:Connect(hookButton)

-- Things the server tells this player about
local function onRemote(name, effect)
	local remote = Remotes:FindFirstChild(name)
	if remote and remote:IsA("RemoteEvent") then
		remote.OnClientEvent:Connect(function()
			play(effect)
		end)
	end
end
onRemote("ButterflySpawned", "butterfly")
onRemote("ButterflyCaught", "reward")
onRemote("CatFriendshipUpdate", "cat")
onRemote("CuratorDialogue", "reward")

------------------------------------------------------------------------
-- Music
-- Each area has its own Sound, so its playlist picks up where it left off
-- when the player comes back.
------------------------------------------------------------------------

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

-- Which area the player is in right now
local function currentZone()
	if (player:GetAttribute("ViewingMuseumOf") or 0) ~= 0 then
		return "museum"
	end
	if (player:GetAttribute("ViewingHomeOf") or 0) ~= 0 then
		return "home"
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return "street"
	end
	local x, z = root.Position.X, root.Position.Z
	local lot = WorldConfig.Lot
	local zone = "street"
	if math.abs(z) > lot.FrontSetback then
		for _, centerX in ipairs(lot.CentersX) do
			if math.abs(x - centerX) <= lot.Width / 2 then
				return "garden"
			end
		end
		local shop, park = WorldConfig.Shop.Position, WorldConfig.Park.Position
		if math.abs(x - shop.X) < 24 and math.abs(z - shop.Z) < 26 then
			return "shop"
		end
		if math.abs(x - park.X) < 24 and math.abs(z - park.Z) < 24 then
			zone = "plaza"
		end
	end
	if x < WorldConfig.Street.StartX then
		zone = "plaza"
	end
	-- After dark the street and plaza share one sleepy playlist
	local hour = Lighting.ClockTime
	if hour >= 19.5 or hour < 5.5 then
		zone = "night"
	end
	return zone
end

local players = {}   -- zone -> { sound, index }
local function getZonePlayer(zone)
	local list = MUSIC[zone]
	if not list or #list == 0 then
		return nil
	end
	local entry = players[zone]
	if entry then
		return entry
	end
	local sound = Instance.new("Sound")
	sound.Name = "Music_" .. zone
	sound.Volume = 0
	sound.SoundGroup = musicGroup
	sound.Parent = SoundService
	entry = { sound = sound, index = math.random(1, #list), list = list }
	sound.SoundId = list[entry.index]
	sound.Looped = #list == 1
	-- When a track ends the playlist moves on
	sound.Ended:Connect(function()
		entry.index = entry.index % #list + 1
		sound.SoundId = list[entry.index]
		if entry.active then
			sound:Play()
		end
	end)
	players[zone] = entry
	return entry
end

local function fade(sound, volume, onDone)
	local tween = TweenService:Create(sound, TweenInfo.new(FADE_TIME, Enum.EasingStyle.Sine), { Volume = volume })
	if onDone then
		tween.Completed:Connect(onDone)
	end
	tween:Play()
end

local playing = nil
local function switchTo(zone)
	if zone == playing then
		return
	end
	local old = playing and players[playing]
	if old then
		old.active = false
		local sound = old.sound
		fade(sound, 0, function()
			if not old.active then
				sound:Pause()
			end
		end)
	end
	playing = zone
	local new = getZonePlayer(zone)
	if new then
		new.active = true
		if new.sound.IsPaused and new.sound.TimePosition > 0 then
			new.sound:Resume()
		else
			new.sound:Play()
		end
		fade(new.sound, MUSIC_VOLUME)
	end
end

task.spawn(function()
	task.wait(3)
	local candidate, since = nil, 0
	while true do
		local zone = currentZone()
		if zone ~= candidate then
			candidate, since = zone, os.clock()
		end
		-- The first track starts at once. After that, wait until the player has settled.
		if candidate ~= playing and (playing == nil or os.clock() - since >= SETTLE_TIME) then
			switchTo(candidate)
		end
		task.wait(0.5)
	end
end)
