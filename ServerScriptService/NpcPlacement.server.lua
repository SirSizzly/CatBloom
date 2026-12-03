-- NpcPlacement.server.lua (ServerScriptService)
--
-- Stands each fixed NPC on the marker that was built for them, every time the
-- server starts.
--
-- This exists because of a bug that looked like the Curator had been deleted.
-- He had not: when the museum was rebuilt as a rotunda on December 1 the whole
-- interior moved down to about y -259, and the NPC folder did not move with
-- it. So Curator Bloom was left standing at y 1, exactly 260 studs above his
-- own desk, in open air where nobody would ever walk. The tutorial opens with
-- his line and the story layer is built on him, so a player met nobody.
--
-- The marker parts were already in the world and already in the right place
-- (CuratorSpot, ShopkeeperSpot), which is what made the gap measurable: same
-- x, same z, 260 studs of y. Nothing was reading them.
--
-- So rather than nudging a model in the place and hoping, this re-seats them
-- from the markers on every boot. A builder run can move a room as far as it
-- likes and the people in it follow. It also warns when it has to move
-- somebody a long way, because a silent correction hides the next bug as
-- effectively as a silent failure caused this one.

local Workspace = game:GetService("Workspace")

-- Who stands on what. Named rather than matched by a pattern, because
-- "CuratorAtDesk" and "CuratorSpot" do not match by any rule worth writing,
-- and a list you can read is better than one you have to work out.
local PLACEMENTS = {
	{ npc = "CuratorAtDesk", spot = "CuratorSpot" },
	{ npc = "Shopkeeper", spot = "ShopkeeperSpot" },
}

-- Anything further off than this is reported. A stud or two is the difference
-- between a model's pivot and its feet and is not worth saying anything about.
local QUIET = 1.5

local function findIn(root, name)
	for _, d in ipairs(root:GetDescendants()) do
		if d.Name == name then
			return d
		end
	end
	return nil
end

local function seat(world, placement)
	local npc = findIn(world, placement.npc)
	local spot = findIn(world, placement.spot)
	if not npc then
		warn(("[NpcPlacement] %s is not in the world at all"):format(placement.npc))
		return
	end
	if not (spot and spot:IsA("BasePart")) then
		warn(("[NpcPlacement] %s has no %s to stand on"):format(placement.npc, placement.spot))
		return
	end

	local box, size = npc:GetBoundingBox()
	local feet = box.Position.Y - size.Y / 2
	local standing = spot.Position.Y + spot.Size.Y / 2
	local drop = feet - standing

	if math.abs(drop) <= QUIET then
		return
	end

	-- Move only the height and keep the facing. Which way an NPC looks was set
	-- by whoever built them and is not this script's business: there is a
	-- separate complaint open about things facing the wrong way and guessing
	-- here would muddy it.
	local pivot = npc:GetPivot()
	npc:PivotTo(pivot - Vector3.new(0, drop, 0))
	warn(("[NpcPlacement] %s was %.0f studs off their mark and has been put back on it")
		:format(placement.npc, drop))
end

local function run()
	local world = Workspace:WaitForChild("CatBloomWorld", 30)
	if not world then
		warn("[NpcPlacement] No CatBloomWorld, so nobody was seated")
		return
	end
	for _, placement in ipairs(PLACEMENTS) do
		local ok, err = pcall(seat, world, placement)
		if not ok then
			warn(("[NpcPlacement] %s failed: %s"):format(placement.npc, tostring(err)))
		end
	end
end

run()

print("[NpcPlacement] Ready")
