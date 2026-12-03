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
	cat = { id = "rbxassetid://134699420140804", volume = 0.4 },        -- Short cat meow
	-- A handbell on Juniper's cart. Three seconds and quiet, because every
	-- player in the server hears it whether or not they are on the street.
	bell = { id = "rbxassetid://9113421363", volume = 0.3 },            -- Bell Rings 10 (Pro Sound Effects)
	-- Leaves in a short burst. The file is nearly five seconds of breeze, so
	-- `stopAfter` keeps only the front of it and it reads as a rustle rather
	-- than as the wind getting up.
	rustle = { id = "rbxassetid://9114518577", volume = 0.4, pitch = 1.15, stopAfter = 1 },
	-- Butterfly catching. Built in sounds, so they always load. The chime's
	-- pitch comes with the cue and rises a step per clean swing.
	chime = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.4, pitch = 1.3 },
	swing = { id = "rbxasset://sounds/swoosh.wav", volume = 0.35, pitch = 1.1 },
	whiff = { id = "rbxasset://sounds/swoosh.wav", volume = 0.25, pitch = 0.8 },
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
local generation = {}
local function play(name, pitch)
	local sound = effects[name]
	if not sound then
		return
	end
	-- A cue may ask for its own pitch this once; otherwise the slot's own
	sound.PlaybackSpeed = (type(pitch) == "number" and pitch) or (SOUNDS[name] and SOUNDS[name].pitch) or 1
	-- The same effect never stacks on itself within a tenth of a second
	local now = os.clock()
	if lastPlayed[name] and now - lastPlayed[name] < 0.1 then
		return
	end
	lastPlayed[name] = now
	sound:Play()

	-- Some of the sound effects are long recordings and only the front of
	-- them is wanted. The generation count means a second play inside the
	-- window is not cut short by the first one's timer.
	local cut = SOUNDS[name] and SOUNDS[name].stopAfter
	if cut then
		local mine = (generation[name] or 0) + 1
		generation[name] = mine
		task.delay(cut, function()
			if generation[name] == mine then
				sound:Stop()
			end
		end)
	end
end

-- Dialogue blips, the way Animal Crossing does a voice: one short sound per
-- few characters as a line types out, pitched per speaker so Rowan sounds low
-- and Marigold sounds high. No words, just the shape of someone talking.
--
-- These do not go through play() above. That guard refuses the same effect
-- twice inside a tenth of a second, which is exactly what a blip train is, and
-- one Sound cannot overlap itself, so a small pool is round robined instead.
--
-- BLIP_ID is a built in sound so it always loads and can never be moderated
-- away. Swap this one line for a softer voice blip once one is picked.
local BLIP_ID = "rbxasset://sounds/electronicpingshort.wav"
local BLIP_CUT = 0.07   -- only the front of it, so it blips instead of ringing
local BLIP_VOICES = 4

local blipPool = {}
for index = 1, BLIP_VOICES do
	local sound = Instance.new("Sound")
	sound.Name = "Blip" .. index
	sound.SoundId = BLIP_ID
	sound.Volume = 0.14
	sound.SoundGroup = sfxGroup
	sound.Parent = SoundService
	blipPool[index] = sound
end
local blipNext = 1

local function blip(pitch)
	local sound = blipPool[blipNext]
	blipNext = blipNext % BLIP_VOICES + 1
	sound.PlaybackSpeed = math.clamp(tonumber(pitch) or 1, 0.3, 3)
	sound.TimePosition = 0
	sound:Play()
	-- Four voices at roughly one blip every 40ms means a slot is not reused
	-- for about 160ms, well past this cut, so nothing clips its successor.
	task.delay(BLIP_CUT, function()
		sound:Stop()
	end)
end

-- The same effect, played from a spot in the world instead of flat in the
-- player's ears. Used where the player is standing on the thing that made the
-- noise, so it comes from the right direction and a visitor in the garden
-- hears it too. Its own Sound each time, because a pooled one parented to
-- SoundService cannot be in two places at once.
local function playAt(name, position)
	local info = SOUNDS[name]
	if not info or not position or info.id == 0 or info.id == "" then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Name = "SfxAt_" .. name
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = CFrame.new(position)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Parent = workspace

	local sound = Instance.new("Sound")
	sound.SoundId = info.id
	sound.Volume = info.volume or 0.4
	sound.PlaybackSpeed = info.pitch or 1
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 8
	sound.RollOffMaxDistance = 70
	sound.SoundGroup = sfxGroup
	sound.Parent = anchor
	sound:Play()

	-- Taken down on its own, whether or not the sound ever loaded
	task.delay(math.min(info.stopAfter or 6, 6), function()
		anchor:Destroy()
	end)
end

_G.CatBloomSound = { Play = play, PlayAt = playAt, Blip = blip }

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

-- A cue from ServerStorage.WorldCues: the bell when Juniper pulls up, the
-- meow when the cat passing through walks in, the rustle when the patch by
-- the gate is gathered. The server sends the name of a slot in the SOUNDS
-- table above and, for a cue that belongs to a spot, where it happened.
--
-- An unknown slot is warned about rather than ignored. A cue fires on one
-- morning in a fortnight, so one that quietly played nothing would never be
-- noticed by anybody.
task.spawn(function()
	local remote = Remotes:WaitForChild("WorldCue", 60)
	if not remote or not remote:IsA("RemoteEvent") then
		return
	end
	remote.OnClientEvent:Connect(function(payload)
		if type(payload) ~= "table" or type(payload.sound) ~= "string" then
			return
		end
		if not SOUNDS[payload.sound] then
			warn("[Sound] world cue asked for a sound that is not here: " .. payload.sound)
			return
		end
		if typeof(payload.position) == "Vector3" then
			playAt(payload.sound, payload.position)
		else
			play(payload.sound, payload.pitch)
		end
	end)
end)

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
	entry = { sound = sound, index = math.random(1, #list), list = list, startedAt = 0 }
	sound.SoundId = list[entry.index]
	-- Every zone's player loops its current track too, so a single-track
	-- zone never goes quiet and a multi-track one is caught by the watchdog
	-- below rather than relying on Ended, which does not fire if the sound
	-- was paused at the end or if the asset failed to load.
	sound.Looped = true
	players[zone] = entry
	return entry
end

-- Moves a zone's player on to its next track and starts it
local function nextTrack(entry)
	if #entry.list > 1 then
		entry.index = entry.index % #entry.list + 1
	end
	entry.sound.SoundId = entry.list[entry.index]
	entry.sound.TimePosition = 0
	entry.startedAt = os.clock()
	entry.sound:Play()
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
			new.sound.TimePosition = 0
			new.sound:Play()
		end
		new.startedAt = os.clock()
		fade(new.sound, MUSIC_VOLUME)
	end
end

-- The watchdog. Music used to stop now and then: a track that reached its
-- end while the player was fading, or an asset that never loaded, left the
-- zone silent until the next area change. Now the active zone is checked
-- every half second: a track that has stopped is moved on, a track that
-- has not loaded within LOAD_PATIENCE is skipped, and a multi-track zone
-- changes track once the current one has played through once.
local LOAD_PATIENCE = 12
local function watchdog()
	local entry = playing and players[playing]
	if not entry or not entry.active then
		return
	end
	local sound = entry.sound
	local age = os.clock() - (entry.startedAt or 0)
	if not sound.IsLoaded then
		if age > LOAD_PATIENCE then
			warn("[Sound] music track did not load, skipping: " .. tostring(sound.SoundId))
			nextTrack(entry)
		end
		return
	end
	if not sound.IsPlaying and not sound.IsPaused then
		-- Stopped by itself
		nextTrack(entry)
		if sound.Volume < MUSIC_VOLUME - 0.01 then
			fade(sound, MUSIC_VOLUME)
		end
		return
	end
	-- A looped track in a multi-track zone: move on at the loop point
	if #entry.list > 1 and sound.TimeLength > 0 and age > sound.TimeLength - 0.25 then
		nextTrack(entry)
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
		pcall(watchdog)
		task.wait(0.5)
	end
end)
