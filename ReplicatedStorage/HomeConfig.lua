-- HomeConfig.lua (ModuleScript in ReplicatedStorage)
-- The player's home: the inside of the cottage on their lot. Achievements
-- become trophies that the owner arranges on display spots, and the home
-- grows room by room. Read by HomeSystem (server), HomeController (client)
-- and build-scripts/HOME_INTERIOR.lua.

local HomeConfig = {}

-- The home interior is a separate building far from the street, reached
-- through the cottage door. Everyone inside shares the rooms. Each player's
-- device draws the trophies of the home they are visiting.
HomeConfig.Origin = Vector3.new(0, -260, 1500)   -- Below the horizon, like the museum interior

-- Each level opens one more room. slots is the total number of display
-- spots the home has at that level. Expansions cost Petals only.
HomeConfig.Levels = {
	{ name = "Cozy Cottage", room = "Living Room", cost = 0, slots = 8,
		blurb = "A mantel and a sideboard for your first trophies." },
	{ name = "Trophy Room", room = "Trophy Room", cost = 15000, slots = 20,
		blurb = "A room lined with sideboards. Twelve more display spots, and a second storey on your cottage." },
	{ name = "Sunroom", room = "Sunroom", cost = 60000, slots = 28,
		blurb = "A bright glass room with eight plinths, and a turret on your cottage." },
	{ name = "Hall of Fame", room = "Hall of Fame", cost = 200000, slots = 60,
		blurb = "A grand hall with twelve plinths and four gallery shelves, thirty two spots in all, and a glass conservatory behind your cottage." },
}

-- Where each room stands, in home-local studs (x east, z south), matching
-- the shell in build-scripts/HOME_INTERIOR.lua. The living room is level 1
-- and always open. HomeRoomGuard uses these to keep anyone out of a room
-- the home does not have yet, whatever their device says about the boards.
-- holdAt is where a trespasser is set down: just inside the living room,
-- facing away from the closed door.
HomeConfig.RoomBounds = {
	{ level = 2, name = "Trophy Room", x0 = 17, x1 = 41, z0 = -11, z1 = 11, holdAt = Vector3.new(12, 0, 0) },
	{ level = 3, name = "Sunroom", x0 = -41, x1 = -17, z0 = -11, z1 = 11, holdAt = Vector3.new(-12, 0, 0) },
	{ level = 4, name = "Hall of Fame", x0 = -18, x1 = 18, z0 = -43, z1 = -13, holdAt = Vector3.new(0, 0, -8) },
}

-- The locked room a home-local position is inside, for a home at this level
function HomeConfig.LockedRoomAt(localPos, level)
	for _, room in ipairs(HomeConfig.RoomBounds) do
		if room.level > level
			and localPos.X > room.x0 and localPos.X < room.x1
			and localPos.Z > room.z0 and localPos.Z < room.z1 then
			return room
		end
	end
	return nil
end

HomeConfig.MaxLevel = #HomeConfig.Levels
HomeConfig.TotalSlots = HomeConfig.Levels[HomeConfig.MaxLevel].slots

-- The home level a display spot belongs to
function HomeConfig.GetSlotLevel(slotId)
	for level, info in ipairs(HomeConfig.Levels) do
		if slotId <= info.slots then
			return level
		end
	end
	return nil
end

function HomeConfig.GetSlotCount(level)
	local info = HomeConfig.Levels[math.clamp(level or 1, 1, HomeConfig.MaxLevel)]
	return info.slots
end

return HomeConfig
