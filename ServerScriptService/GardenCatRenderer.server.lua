-- GardenCatRenderer.server.lua (ServerScriptService)
-- Puts the cats that visit a garden into the world.
--
-- CatSpawner decides which cat arrives. This script gives it a body, lets it
-- wander around its owner's garden, sit down for a rest now and then, and be
-- petted through a prompt. A generated mesh named Cat_<Species> in
-- ReplicatedStorage.Assets is used when it exists. Until then each species
-- gets a simple cat built from parts in its own coat colors.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local SitRewardConfig = require(game:GetService("ServerStorage"):WaitForChild("SitRewardConfig"))
-- A cue is polish, so a missing module must never take a system down with it.
-- A bare WaitForChild here would block this whole script for ever if only the
-- scripts were synced and ServerStorage was not.
local cuesModule = ServerStorage:WaitForChild("WorldCues", 10)
local WorldCues = cuesModule and require(cuesModule) or { Play = function() end }
if not cuesModule then
	warn("[GardenCatRenderer] ServerStorage.WorldCues is missing, so its cues are off")
end

local WALK_SPEED = 5            -- Studs per second
local REST_MIN, REST_MAX = 2, 7 -- Seconds a cat pauses between walks
local SIT_CHANCE = 0.35

-- Cat comforts are the one kind of decoration the cats notice. A piece placed
-- in the garden becomes somewhere a cat will walk to and settle for a while,
-- which is the whole point of buying one: you see your cats use it.
--   settle: seconds it stays there, so a bed holds a cat far longer than a bowl
--   pose:   how it sits once it arrives
--   room:   how many cats the piece takes at once
--   rise:   how far up the piece the cat ends up, as a share of its height, so
--           1 is standing on top of it and 0 is on the grass beside it. A share
--           rather than a number of studs, because the renderer scales every
--           mesh to its own footprint and a fixed height would float or sink.
local COMFORTS = {
	cat_bed =         { settle = 26, pose = "sleep",  room = 1, rise = 0.5 },
	window_perch =    { settle = 22, pose = "sleep",  room = 1, rise = 1 },
	cat_tower =       { settle = 20, pose = "sit",    room = 2, rise = 1 },
	yarn_basket =     { settle = 11, pose = "crouch", room = 1, rise = 0.5 },
	cat_bowl =        { settle = 8,  pose = "crouch", room = 2, rise = 0 },
	scratching_post = { settle = 7,  pose = "stand",  room = 1, rise = 0 },
}
local COMFORT_CHANCE = 0.45 -- How often a cat heads for a comfort over the grass
local DECOR_FOLDER = "Decorations"

-- Who is sitting on what, so two cats do not end up inside the same bed.
-- Keyed on the rendered decoration model and cleared when the model goes.
local comfortTaken = setmetatable({}, { __mode = "k" })

local RARITY_GLOW = {
	Rare = Color3.fromRGB(110, 160, 240),
	Epic = Color3.fromRGB(180, 120, 230),
	Legendary = Color3.fromRGB(250, 190, 80),
	Mythic = Color3.fromRGB(240, 110, 150),
}

-- Coat colors picked from words in the species name, so a Marmalade is orange
-- and a Snowpaw is white without a hand-written table for all 32
local COAT_WORDS = {
	{ "marmalade", Color3.fromRGB(240, 160, 90) }, { "tabby", Color3.fromRGB(226, 170, 110) },
	{ "snow", Color3.fromRGB(245, 245, 250) }, { "ghost", Color3.fromRGB(232, 232, 244) },
	{ "phantom", Color3.fromRGB(236, 236, 246) }, { "moon", Color3.fromRGB(214, 220, 240) },
	{ "raindrop", Color3.fromRGB(150, 180, 220) }, { "tide", Color3.fromRGB(130, 190, 214) },
	{ "deep", Color3.fromRGB(60, 80, 130) }, { "storm", Color3.fromRGB(110, 116, 136) },
	{ "ash", Color3.fromRGB(84, 80, 86) }, { "cinder", Color3.fromRGB(120, 90, 84) },
	{ "void", Color3.fromRGB(40, 36, 52) }, { "nebula", Color3.fromRGB(70, 60, 110) },
	{ "dusk", Color3.fromRGB(150, 120, 170) }, { "wisteria", Color3.fromRGB(196, 170, 232) },
	{ "silk", Color3.fromRGB(250, 240, 230) }, { "persian", Color3.fromRGB(240, 226, 214) },
	{ "peach", Color3.fromRGB(250, 196, 170) }, { "sakura", Color3.fromRGB(250, 200, 216) },
	{ "honey", Color3.fromRGB(240, 196, 100) }, { "phoenix", Color3.fromRGB(240, 120, 70) },
	{ "forest", Color3.fromRGB(120, 150, 110) }, { "lucky", Color3.fromRGB(236, 214, 180) },
	{ "aurora", Color3.fromRGB(150, 220, 200) }, { "diamond", Color3.fromRGB(210, 230, 240) },
	{ "celestial", Color3.fromRGB(252, 250, 240) }, { "royal", Color3.fromRGB(214, 160, 90) },
}
local COAT_FALLBACK = {
	Color3.fromRGB(226, 190, 150), Color3.fromRGB(200, 200, 206), Color3.fromRGB(170, 140, 120),
	Color3.fromRGB(240, 220, 190), Color3.fromRGB(150, 150, 160),
}

local catFolder = Workspace:FindFirstChild("GardenCats") or Instance.new("Folder")
catFolder.Name = "GardenCats"
catFolder.Parent = Workspace

local catsByUser = {}   -- userId -> { instanceId -> model }

local function coatColor(species)
	local lower = string.lower(species or "")
	for _, entry in ipairs(COAT_WORDS) do
		if string.find(lower, entry[1], 1, true) then
			return entry[2]
		end
	end
	local sum = 0
	for i = 1, #lower do
		sum = sum + string.byte(lower, i)
	end
	return COAT_FALLBACK[sum % #COAT_FALLBACK + 1]
end

local function piece(model, root, name, size, offset, color, sphere)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Anchored = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = root.CFrame * offset
	if sphere then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = p
	weld.Parent = p
	p.Parent = model
	return p
end

-- A simple cat facing along the root's look direction (-Z)
local function buildBody(model, root, species)
	local coat = coatColor(species)
	local dark = coat:Lerp(Color3.new(0, 0, 0), 0.25)
	local cream = coat:Lerp(Color3.new(1, 1, 1), 0.6)
	local pink = Color3.fromRGB(250, 180, 196)

	piece(model, root, "Body", Vector3.new(1.5, 1.4, 2.4), CFrame.new(0, 0, 0.2), coat, true)
	piece(model, root, "Chest", Vector3.new(1, 0.9, 0.8), CFrame.new(0, -0.1, -0.8), cream, true)
	piece(model, root, "Head", Vector3.new(1.5, 1.35, 1.35), CFrame.new(0, 0.75, -1.15), coat, true)
	piece(model, root, "Muzzle", Vector3.new(0.7, 0.45, 0.4), CFrame.new(0, 0.55, -1.75), cream, true)
	piece(model, root, "Nose", Vector3.new(0.18, 0.14, 0.14), CFrame.new(0, 0.66, -1.95), pink, true)
	for _, side in ipairs({ -1, 1 }) do
		local ear = Instance.new("WedgePart")
		ear.Name = "Ear"
		ear.Size = Vector3.new(0.3, 0.55, 0.5)
		ear.Color = dark
		ear.Material = Enum.Material.SmoothPlastic
		ear.CanCollide = false
		ear.CanQuery = false
		ear.CanTouch = false
		ear.Massless = true
		ear.CFrame = root.CFrame * CFrame.new(side * 0.45, 1.55, -1.1) * CFrame.Angles(0, math.rad(side * 90), 0)
		local earWeld = Instance.new("WeldConstraint")
		earWeld.Part0 = root
		earWeld.Part1 = ear
		earWeld.Parent = ear
		ear.Parent = model

		piece(model, root, "Eye", Vector3.new(0.22, 0.3, 0.12), CFrame.new(side * 0.34, 0.9, -1.76), Color3.fromRGB(50, 44, 48), true)
		piece(model, root, "FrontLeg", Vector3.new(0.4, 0.8, 0.4), CFrame.new(side * 0.42, -0.85, -0.55), coat, true)
		piece(model, root, "BackLeg", Vector3.new(0.45, 0.8, 0.5), CFrame.new(side * 0.45, -0.85, 0.9), coat, true)
		piece(model, root, "Paw", Vector3.new(0.42, 0.24, 0.5), CFrame.new(side * 0.42, -1.2, -0.65), cream, true)
	end
	piece(model, root, "Tail", Vector3.new(0.34, 1.7, 0.34), CFrame.new(0, 0.75, 1.5) * CFrame.Angles(math.rad(-28), 0, 0), dark, true)
	piece(model, root, "TailTip", Vector3.new(0.4, 0.5, 0.4), CFrame.new(0, 1.5, 1.92), cream, true)
end

local function useMesh(model, root, species)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local template = assets and assets:FindFirstChild("Cat_" .. tostring(species))
	if not template then
		return false
	end
	local clone = template:Clone()
	clone.Name = "Mesh"
	local parts = clone:IsA("BasePart") and { clone } or {}
	for _, item in ipairs(clone:GetDescendants()) do
		if item:IsA("BasePart") then
			table.insert(parts, item)
		end
	end
	if #parts == 0 then
		clone:Destroy()
		return false
	end
	clone.Parent = model
	-- Generated cats face -Z, the same way the root looks. Stand them on the ground.
	local size = clone:IsA("Model") and clone:GetExtentsSize() or clone.Size
	clone:PivotTo(root.CFrame * CFrame.new(0, size.Y / 2 - 1.3, 0))
	for _, p in ipairs(parts) do
		p.Anchored = false
		p.CanCollide = false
		p.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = p
		weld.Parent = p
	end
	return true
end

-- Where a cat may roam: the grass around and behind the cottage, inside the hedge
local function randomSpot(player, lot)
	local base = WorldConfig.GetLotCFrame(lot:GetAttribute("LotIndex"))

	-- An owner who has sat down in their own garden is worth walking over to.
	-- Not on every pick: a cat that beelines every time reads as a magnet
	-- rather than a cat, so it comes over most of the time and wanders the
	-- rest. SitRewards decides how long somebody has to have been sitting.
	local seated = _G.SeatedInGarden and _G.SeatedInGarden(player)
	if seated and math.random() < SitRewardConfig.CatComeOverChance then
		local angle = math.random() * math.pi * 2
		local near = 2.4 + math.random() * math.max(SitRewardConfig.CatSitRadius - 2.4, 0.5)
		return Vector3.new(
			seated.X + math.cos(angle) * near,
			(base * CFrame.new(0, 1.45, 0)).Position.Y,
			seated.Z + math.sin(angle) * near)
	end

	local maxPlots = _G.GetMaxPlots and _G.GetMaxPlots(player) or WorldConfig.Lot.BasePlots
	local backZ = WorldConfig.GetGardenBackZ(maxPlots) - 1.5
	local x = (math.random() * 2 - 1) * (WorldConfig.Lot.Width / 2 - 4)
	local z = 21.5 + math.random() * math.max(backZ - 21.5, 2)
	return (base * CFrame.new(x, 1.45, z)).Position
end

-- A free cat comfort on this lot, if there is one and it has room. Returns the
-- spot to stand, the plan for settling there, and the claim to let go of after.
local function freeComfort(lot)
	local folder = lot and lot:FindFirstChild(DECOR_FOLDER)
	if not folder then
		return nil
	end
	local options = {}
	for _, model in ipairs(folder:GetChildren()) do
		local plan = COMFORTS[model:GetAttribute("DecoId")]
		if plan and (comfortTaken[model] or 0) < plan.room then
			local pivot = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
			if pivot then
				table.insert(options, { model = model, plan = plan, pivot = pivot })
			end
		end
	end
	if #options == 0 then
		return nil
	end
	local pick = options[math.random(#options)]
	-- Stand on the piece rather than beside it, nudged off centre so two cats
	-- sharing a tower are not in the same place. Height is measured from the
	-- piece's own footing, because a decoration model's centre sits halfway up
	-- it and a tall tower would otherwise leave a cat hovering in the air.
	local box, size = pick.model:GetBoundingBox()
	local centre = box.Position
	local footing = centre.Y - size.Y / 2
	local nudge = pick.plan.room > 1 and 0.9 or 0.25
	local spot = Vector3.new(
		centre.X + (math.random() * 2 - 1) * nudge,
		footing + 1.45 + size.Y * (pick.plan.rise or 0),
		centre.Z + (math.random() * 2 - 1) * nudge
	)
	comfortTaken[pick.model] = (comfortTaken[pick.model] or 0) + 1
	local released = false
	local function release()
		if released then
			return
		end
		released = true
		comfortTaken[pick.model] = math.max((comfortTaken[pick.model] or 1) - 1, 0)
	end
	return spot, {
		settle = pick.plan.settle,
		pose = pick.plan.pose,
		release = release,
		-- Which piece this is. Naming a cat happens in its bed and nowhere
		-- else, so the settle below has to be able to tell a bed from a bowl.
		decoId = pick.model:GetAttribute("DecoId"),
	}
end

-- Poses and the lying drop live in ServerStorage.CatPoses, shared with the
-- companion cat at home so the two never drift apart.
local CatPoses = require(ServerStorage:WaitForChild("CatPoses"))
local POSES = CatPoses.POSES
local lieDrop = CatPoses.LieDrop

-- `nextSpot` gives the place to walk to next and `alive` says whether there is
-- still anybody to walk for. A garden cat walks for as long as its owner is in
-- the server; the cat out on the street belongs to nobody and walks all day.
-- `nextSpot` may also return a plan, which is a comfort to settle on when it
-- gets there instead of taking an ordinary short rest.
local function wander(model, root, nextSpot, alive)
	task.spawn(function()
		while model.Parent and alive() do
			local target, plan = nextSpot()
			local from = root.Position
			local flat = Vector3.new(target.X, from.Y, target.Z)
			local distance = (flat - from).Magnitude
			if distance > 1 then
				root.CFrame = CFrame.lookAt(from, flat)
				local tween = TweenService:Create(root, TweenInfo.new(distance / WALK_SPEED, Enum.EasingStyle.Linear),
					{ CFrame = CFrame.lookAt(flat, flat + (flat - from).Unit) })
				tween:Play()
				tween.Completed:Wait()
			end
			if not model.Parent then
				if plan then
					plan.release()
				end
				break
			end
			-- On a comfort, settle into the pose that piece asks for and stay
			-- put. The claim is let go whatever happens, so a cat that leaves
			-- mid-nap does not keep a bed to itself for the rest of the round.
			if plan then
				local pose = POSES[plan.pose] or POSES.stand
				local ground = root.CFrame
				local perch = ground
				-- The walk above runs flat along the grass, so anything the cat
				-- is meant to be up on is a hop at the end rather than a slide
				-- up through the air on the way over.
				local climb = target.Y - ground.Position.Y
				if math.abs(climb) > 0.15 then
					perch = ground + Vector3.new(0, climb, 0)
					TweenService:Create(root, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
						{ CFrame = perch }):Play()
					task.wait(0.4)
				end
				local drop = pose.sink and lieDrop(model, root, pose.roll) or (pose.drop or 0)
				local settled = perch * CFrame.new(0, -drop, 0)
					* CFrame.Angles(math.rad(pose.pitch or 0), 0, math.rad(pose.roll or 0))
				TweenService:Create(root, TweenInfo.new(0.5), { CFrame = settled }):Play()

				-- A cat asleep in its own bed is the one moment you can name
				-- it. The prompt lives only as long as the nap, so the bed is
				-- somewhere you go on purpose rather than a button on a menu.
				-- Its own key, so it never swallows the Pet prompt beside it.
				local namePrompt
				if plan.decoId == "cat_bed" and root:GetAttribute("Adopted") then
					namePrompt = Instance.new("ProximityPrompt")
					namePrompt.Name = "CatNamePrompt"
					namePrompt.ActionText = "Name"
					namePrompt.ObjectText = "Sleeping"
					namePrompt.HoldDuration = 0
					namePrompt.MaxActivationDistance = 7
					namePrompt.KeyboardKeyCode = Enum.KeyCode.N
					namePrompt.GamepadKeyCode = Enum.KeyCode.ButtonX
					namePrompt.RequiresLineOfSight = false
					namePrompt.Parent = root
				end

				task.wait(plan.settle)
				if namePrompt then
					namePrompt:Destroy()
				end
				if model.Parent then
					TweenService:Create(root, TweenInfo.new(0.45), { CFrame = ground }):Play()
					task.wait(0.5)
				end
				plan.release()
				continue
			end
			-- Rest. Sometimes sit back on the haunches for a while.
			local rest = REST_MIN + math.random() * (REST_MAX - REST_MIN)
			if math.random() < SIT_CHANCE then
				local standing = root.CFrame
				TweenService:Create(root, TweenInfo.new(0.4), { CFrame = standing * CFrame.Angles(math.rad(22), 0, 0) }):Play()
				task.wait(rest + 3)
				if model.Parent then
					TweenService:Create(root, TweenInfo.new(0.3), { CFrame = standing }):Play()
					task.wait(0.35)
				end
			else
				task.wait(rest)
			end
		end
	end)
end

-- What to call a cat: the name its owner gave it if there is one, otherwise the
-- species. A custom name never replaces the species underneath, so a renamed
-- cat is still a Sakura Bobtail in the collection book and the museum.
local function catLabel(cat)
	local custom = cat.customName
	if type(custom) == "string" and custom ~= "" then
		return custom
	end
	return cat.name or "Cat"
end

-- Name, and for a visitor a row of hearts showing how close it is to staying
-- Published on the root so anything else can find the cat that still has
-- trust to give, without having to read the hearts off its name tag.
local function markWantsPetting(root, cat)
	if not root then
		return
	end
	local needed = cat.trustNeeded or 3
	local trust = math.clamp(cat.trust or 0, 0, needed)
	root:SetAttribute("WantsPetting", trust < needed)
end

local function tagText(cat)
	if cat.adopted then
		return catLabel(cat)
	end
	local needed = cat.trustNeeded or 3
	local trust = math.clamp(cat.trust or 0, 0, needed)
	return catLabel(cat) .. "\n" .. string.rep("♥", trust) .. string.rep("♡", needed - trust)
end

local function removeCat(userId, instanceId)
	local cats = catsByUser[userId]
	local model = cats and cats[instanceId]
	if model then
		model:Destroy()
		cats[instanceId] = nil
	end
end

local function addCat(player, cat)
	local lot = _G.GetPlayerLot and _G.GetPlayerLot(player)
	if not lot or type(cat) ~= "table" or not cat.instanceId then
		return
	end
	catsByUser[player.UserId] = catsByUser[player.UserId] or {}
	if catsByUser[player.UserId][cat.instanceId] then
		return
	end

	local model = Instance.new("Model")
	model.Name = "Cat_" .. tostring(cat.species)

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1.4, 1.2, 2.2)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CFrame = CFrame.new(randomSpot(player, lot))
	root.Parent = model
	model.PrimaryPart = root

	if not useMesh(model, root, cat.species) then
		buildBody(model, root, cat.species)
	end

	local glowColor = RARITY_GLOW[cat.rarity]
	if glowColor then
		local glow = Instance.new("PointLight")
		glow.Color = glowColor
		glow.Range = 9
		glow.Brightness = 0.9
		glow.Parent = root
	end

	-- GardenInteraction handles any prompt named CatPrompt and reads the CatId attribute
	root:SetAttribute("CatId", cat.instanceId)
	root:SetAttribute("OwnerUserId", player.UserId)
	root:SetAttribute("Species", cat.species)
	-- Only a cat that lives here can be named, so a stray wandering through
	-- gets no naming prompt even if it naps in a bed.
	root:SetAttribute("Adopted", cat.adopted and true or false)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CatPrompt"
	prompt.ActionText = cat.adopted and "Pet" or "Befriend"
	prompt.ObjectText = catLabel(cat)
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 7
	-- Its own key, so a cat sitting on a plot never hides the plot's prompt
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.RequiresLineOfSight = false
	prompt.Parent = root

	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Size = UDim2.fromOffset(150, 44)
	tag.StudsOffset = Vector3.new(0, 2.8, 0)
	tag.MaxDistance = 28
	tag.Parent = root
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Name = "Label"
	text.Text = tagText(cat)
	markWantsPetting(root, cat)
	text.TextColor3 = glowColor or Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.4
	text.TextScaled = true
	text.Font = Enum.Font.FredokaOne
	text.Parent = tag

	model.Parent = catFolder
	catsByUser[player.UserId][cat.instanceId] = model

	-- The cat passing through gets a soft meow and a puff at its paws as it
	-- walks in. Only the passing cat: it is the one arrival that is the whole
	-- of somebody's morning, and a meow for every random visitor would turn
	-- the garden into a cattery.
	if cat.daily then
		pcall(WorldCues.Play, "dailyCatArrives", {
			to = player,
			parent = model,
			at = root.Position + Vector3.new(0, 0.4, 0),
		})
	elseif not cat.adopted then
		-- A new visitor gets a silent puff, so the arrival is still a moment
		pcall(WorldCues.Play, "catArrives", {
			to = player,
			parent = model,
			at = root.Position + Vector3.new(0, 0.4, 0),
		})
	end

	wander(model, root, function()
		if math.random() < COMFORT_CHANCE then
			local spot, plan = freeComfort(lot)
			if spot then
				return spot, plan
			end
		end
		return randomSpot(player, lot)
	end, function()
		return player.Parent ~= nil
	end)
end

------------------------------------------------------------------------
-- Hearts
-- Petting a cat floats real hearts up off it, rather than a puff of
-- sparkles. A cat that has just decided to stay gets a bigger burst in gold.
------------------------------------------------------------------------

local HEART_PINKS = {
	Color3.fromRGB(255, 130, 170), Color3.fromRGB(255, 165, 195),
	Color3.fromRGB(250, 145, 185), Color3.fromRGB(255, 190, 210),
}

local function oneHeart(root, index, count, gold)
	local anchor = Instance.new("Part")
	anchor.Name = "Heart"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Locked = true
	-- Spread the burst out a little so they do not stack in a line
	local spread = (index - (count + 1) / 2) * 0.5
	anchor.CFrame = root.CFrame * CFrame.new(spread, 1.4, 0)
	anchor.Parent = root

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "HeartGui"
	billboard.Size = UDim2.new(0, 34, 0, 34)
	billboard.AlwaysOnTop = false
	billboard.LightInfluence = 0
	billboard.Parent = anchor

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 1, 0)
	label.Text = "\u{2665}"
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = gold and Color3.fromRGB(255, 212, 120) or HEART_PINKS[(index - 1) % #HEART_PINKS + 1]
	label.TextStrokeTransparency = 0.6
	label.TextStrokeColor3 = Color3.fromRGB(255, 255, 255)
	label.Parent = billboard

	-- Drift up and sideways, growing then fading out
	local rise = gold and 4.2 or 3
	local drift = (math.random() - 0.5) * 1.6
	local life = gold and 1.8 or 1.3
	local startCFrame = anchor.CFrame
	task.spawn(function()
		local elapsed = 0
		while elapsed < life and anchor.Parent do
			local t = elapsed / life
			anchor.CFrame = startCFrame * CFrame.new(drift * t + math.sin(t * 7) * 0.12, rise * t, 0)
			billboard.Size = UDim2.new(0, 34 * (0.6 + t * 0.7), 0, 34 * (0.6 + t * 0.7))
			label.TextTransparency = t < 0.6 and 0 or (t - 0.6) / 0.4
			label.TextStrokeTransparency = 0.6 + (t < 0.6 and 0 or (t - 0.6) / 0.4 * 0.4)
			elapsed = elapsed + task.wait()
		end
		anchor:Destroy()
	end)
end

local function heartBurst(root, count, gold)
	if not root or not root.Parent then
		return
	end
	for index = 1, count do
		task.delay((index - 1) * 0.08, function()
			if root.Parent then
				oneHeart(root, index, count, gold)
			end
		end)
	end
end

------------------------------------------------------------------------
-- The day's cat, out on the street
--
-- The street was dressed in December and then given one reason to walk down
-- it, which is Juniper's cart, and he is only in town for twelve hours of the
-- day. The cat passing through is in every garden every day, which is the
-- other half of a reason to come out of the gate, except that it was sitting
-- behind the gate rather than beyond it. So it is out here too.
--
-- One body, shared by everybody in the server, standing on the pavement a few
-- studs along from the pitch. It is the same cat as the one at home and not a
-- second one: petting it builds the same trust, through _G.PetDailyCat, which
-- looks up the caller's own passing cat rather than trusting an id off the
-- wire. So a player can win the cat over out here without ever going home,
-- and a player who goes home finds the hearts already filled in.
--
-- Its name tag says nothing about trust, because trust belongs to one player
-- and this body belongs to all of them. The hearts that float off it when it
-- is petted are the feedback, and they are true for anybody watching.
------------------------------------------------------------------------

local STREET_PET_COOLDOWN = 1.5    -- Matches the trust cooldown in CatSpawner

local streetCat = nil              -- The model, while one is standing
local streetPetAt = {}             -- userId -> os.clock() of their last street pet

local function clearStreetCat()
	if streetCat then
		streetCat:Destroy()
		streetCat = nil
	end
end

-- Hearts for whoever just petted it, on the street body rather than the one
-- at home, because the street body is the one they are looking at
local function streetReward(player, result, root)
	if result and result.petted then
		heartBurst(root, result.adopted and 6 or 3, result.adopted)
	elseif result and result.reason == "nothing to win" then
		-- Every player who already owns today's species. The cat likes being
		-- petted all the same, it just has nothing left to give them.
		heartBurst(root, 2, false)
	end
end

-- `catData` is the CatDatabase entry for today's species, `spot` the centre of
-- the patch of pavement it may roam, and `radius` how far along and across it
-- may get. Called again at midnight with tomorrow's cat.
local function placeStreetCat(catData, spot, radius)
	clearStreetCat()
	if type(catData) ~= "table" or not catData.id or typeof(spot) ~= "Vector3" then
		return nil
	end
	local reach = typeof(radius) == "Vector3" and radius or Vector3.new(2.4, 0, 1.3)

	local model = Instance.new("Model")
	model.Name = "StreetCat_" .. tostring(catData.id)

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1.4, 1.2, 2.2)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CFrame = CFrame.new(spot)
	root.Parent = model
	model.PrimaryPart = root

	if not useMesh(model, root, catData.id) then
		buildBody(model, root, catData.id)
	end

	local glowColor = RARITY_GLOW[catData.rarity]
	if glowColor then
		local glow = Instance.new("PointLight")
		glow.Color = glowColor
		glow.Range = 9
		glow.Brightness = 0.9
		glow.Parent = root
	end

	-- Its own prompt name. GardenInteraction leaves it alone apart from the
	-- sound and the sparkle, because this one is answered on the server: a
	-- ProximityPrompt's Triggered already says who pulled it, so there is no
	-- id to send and nothing for a client to claim.
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "StreetCatPrompt"
	prompt.ActionText = "Say hello"
	prompt.ObjectText = catData.name or "Cat"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 7
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	prompt.Triggered:Connect(function(player)
		if not player or not player.Parent then
			return
		end
		local last = streetPetAt[player.UserId] or 0
		if os.clock() - last < STREET_PET_COOLDOWN then
			return
		end
		streetPetAt[player.UserId] = os.clock()
		if not _G.PetDailyCat then
			return
		end
		local ok, result = pcall(_G.PetDailyCat, player)
		if ok then
			streetReward(player, result, root)
		end
	end)

	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Size = UDim2.fromOffset(170, 44)
	tag.StudsOffset = Vector3.new(0, 2.8, 0)
	tag.MaxDistance = 40
	tag.Parent = root
	local text = Instance.new("TextLabel")
	text.Name = "Label"
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	-- No hearts. They would be one player's count on a body everybody shares.
	text.Text = (catData.name or "Cat") .. "\nout exploring"
	text.TextColor3 = glowColor or Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.4
	text.TextScaled = true
	text.Font = Enum.Font.FredokaOne
	text.Parent = tag

	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") then
			item.Locked = true
		end
	end

	model.Parent = catFolder
	streetCat = model

	-- Pads about on the pavement all day. Nobody owns it, so it keeps walking
	-- for as long as it is standing there.
	wander(model, root, function()
		return spot + Vector3.new(
			(math.random() * 2 - 1) * reach.X,
			0,
			(math.random() * 2 - 1) * reach.Z
		)
	end, function()
		return streetCat == model
	end)

	return model
end

_G.PlaceStreetCat = placeStreetCat
_G.ClearStreetCat = clearStreetCat

------------------------------------------------------------------------
-- Hooks for CatSpawner
------------------------------------------------------------------------

_G.OnCatSpawned = addCat

-- Called after every pet while befriending, and when the cat decides to stay
_G.OnCatUpdated = function(player, cat)
	local cats = catsByUser[player.UserId]
	local model = cats and cats[cat.instanceId]
	local root = model and model.PrimaryPart
	if not root then
		return
	end
	local label = root:FindFirstChild("Label", true)
	if label then
		label.Text = tagText(cat)
	end
	markWantsPetting(root, cat)
	local prompt = root:FindFirstChild("CatPrompt")
	if prompt then
		prompt.ActionText = cat.adopted and "Pet" or "Befriend"
	end
	heartBurst(root, cat.adopted and 6 or 3, cat.adopted)
end
-- Called on a pet of a cat that already lives here. Hearts, no change of tag.
_G.OnCatPetted = function(player, cat, reachedMax)
	local cats = catsByUser[player.UserId]
	local model = cats and cats[cat.instanceId]
	local root = model and model.PrimaryPart
	if not root then
		return
	end
	heartBurst(root, reachedMax and 6 or 2, reachedMax)
end
_G.OnCatLeft = function(player, instanceId)
	removeCat(player.UserId, instanceId)
end

Players.PlayerRemoving:Connect(function(player)
	local cats = catsByUser[player.UserId]
	if cats then
		for _, model in pairs(cats) do
			model:Destroy()
		end
		catsByUser[player.UserId] = nil
	end
end)

print("[GardenCatRenderer] Ready")
