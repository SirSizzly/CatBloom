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
	{ name = "Hall of Fame", room = "Hall of Fame", cost = 200000, slots = 40,
		blurb = "A grand hall for your proudest twelve, and a glass conservatory behind your cottage." },
}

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
