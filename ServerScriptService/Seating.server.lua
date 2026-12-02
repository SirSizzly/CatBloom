-- Seating.server.lua (ServerScriptService)
-- Benches, chairs, stools and hammocks you can actually sit on. Sitting is
-- the quietest thing a cozy game can offer: somewhere to stop and look at
-- the garden you made.
--
-- Rather than every builder remembering to add a Seat, this script walks the
-- world and fits one to anything that is clearly made for sitting. It runs
-- again whenever a lot is redrawn or a decoration is placed, so a bench the
-- player buys becomes a bench the player can sit on.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local SEAT_TAG = "CatBloomSeat"

-- Parts that are already a seat top: a Seat goes on them directly
local SEAT_PARTS = {
	BenchSeat = { width = 0.86, seats = 2 },
	Seat = { width = 0.86, seats = 2 },
	SofaSeat = { width = 0.9, seats = 3 },
}

-- Whole decoration models worth sitting on, with how many can sit
local SEAT_MODELS = {
	Decor_wooden_bench = { seats = 2, drop = 0.42 },
	Decor_garden_chair = { seats = 1, drop = 0.5 },
	Decor_mushroom_stool = { seats = 1, drop = 0.62 },
	Decor_hammock = { seats = 1, drop = 0.6 },
	Decor_summer_hammock = { seats = 1, drop = 0.55 },
	Decor_picnic_blanket = { seats = 2, drop = 0.9 },
	Decor_stream_bridge = nil,
}

local function alreadySeated(parent)
	for _, item in ipairs(parent:GetChildren()) do
		if item:IsA("Seat") then
			return true
		end
	end
	return false
end

-- One invisible Seat sitting just above a surface
local function addSeat(parent, cframe, width, depth)
	local seat = Instance.new("Seat")
	seat.Name = "SitHere"
	seat.Size = Vector3.new(width, 0.4, depth)
	seat.CFrame = cframe
	seat.Transparency = 1
	seat.Anchored = true
	seat.CanCollide = false
	seat.Locked = true
	seat.Parent = parent
	CollectionService:AddTag(seat, SEAT_TAG)
	return seat
end

-- A seat top, such as the plank of a bench. Long ones take two people.
local function fitToPart(part)
	local info = SEAT_PARTS[part.Name]
	if not info or alreadySeated(part) then
		return 0
	end
	-- The long side is where people sit along
	local alongX = part.Size.X >= part.Size.Z
	local length = alongX and part.Size.X or part.Size.Z
	local depth = alongX and part.Size.Z or part.Size.X
	local count = (length >= 4.5 and info.seats > 1) and 2 or 1
	for index = 1, count do
		local offset = count == 1 and 0 or (index - 1.5) * (length * 0.42)
		local along = alongX and Vector3.new(offset, 0, 0) or Vector3.new(0, 0, offset)
		addSeat(part, part.CFrame * CFrame.new(along.X, part.Size.Y / 2 + 0.2, along.Z),
			alongX and math.min(length * info.width / count, 3) or math.min(depth, 2.4),
			alongX and math.min(depth, 2.4) or math.min(length * info.width / count, 3))
	end
	return count
end

-- A whole decoration model, such as a bought bench or a mushroom stool
local function fitToModel(model)
	local info = SEAT_MODELS[model.Name]
	if not info or alreadySeated(model) then
		return 0
	end
	local ok, boxCFrame, boxSize = pcall(function()
		local cf, size = model:GetBoundingBox()
		return cf, size
	end)
	if not ok or not boxSize then
		return 0
	end
	local alongX = boxSize.X >= boxSize.Z
	local length = alongX and boxSize.X or boxSize.Z
	local top = boxCFrame.Position.Y - boxSize.Y / 2 + boxSize.Y * info.drop
	local count = (length >= 4.5 and info.seats > 1) and 2 or 1
	for index = 1, count do
		local offset = count == 1 and 0 or (index - 1.5) * (length * 0.4)
		local along = alongX and Vector3.new(offset, 0, 0) or Vector3.new(0, 0, offset)
		local facing = CFrame.new(boxCFrame.Position.X + along.X, top, boxCFrame.Position.Z + along.Z)
			* CFrame.Angles(0, math.atan2(boxCFrame.LookVector.X, boxCFrame.LookVector.Z), 0)
		addSeat(model, facing, math.min(length * 0.8 / count, 3), math.min(alongX and boxSize.Z or boxSize.X, 2.4))
	end
	return count
end

local function fitAll(root)
	local added = 0
	local checked = 0
	for _, item in ipairs(root:GetDescendants()) do
		if item:IsA("BasePart") then
			added = added + fitToPart(item)
		elseif item:IsA("Model") then
			added = added + fitToModel(item)
		end
		checked = checked + 1
		if checked % 900 == 0 then
			task.wait()
		end
	end
	return added
end

local function sweep()
	local world = Workspace:FindFirstChild(WorldConfig.WorldFolderName)
	if not world then
		return 0
	end
	return fitAll(world)
end

task.spawn(function()
	local world = Workspace:WaitForChild(WorldConfig.WorldFolderName, 40)
	if not world then
		return
	end
	task.wait(4)
	local added = sweep()
	print("[Seating] " .. added .. " places to sit")

	-- A redrawn yard or a newly placed decoration brings new seats with it
	local pending = false
	local function sweepSoon()
		if pending then
			return
		end
		pending = true
		task.delay(2.5, function()
			pending = false
			sweep()
		end)
	end
	world.DescendantAdded:Connect(function(item)
		if item:IsA("Model") and SEAT_MODELS[item.Name] then
			sweepSoon()
		elseif item:IsA("BasePart") and SEAT_PARTS[item.Name] then
			sweepSoon()
		end
	end)
end)

-- Standing up when you leave, so nobody comes back welded to a bench
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid then
			humanoid.Sit = false
		end
	end)
end)

_G.RefreshSeating = sweep
