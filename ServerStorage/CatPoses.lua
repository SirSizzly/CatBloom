-- CatPoses.lua (ServerStorage)
-- How a cat holds itself once it has settled somewhere: on a garden comfort,
-- or in the bed at home. Shared by GardenCatRenderer and CompanionCat so the
-- two never drift apart. Pure maths, no instances made, so a run can check
-- it against a hand-built model without a server.

local CatPoses = {}

-- Pitch rocks a cat back on its haunches or dips its nose. Roll lays it over
-- onto its side. `sink` says to work the drop out from the cat's own build
-- instead of a number: a cat on its side is as low as it is wide, so the body
-- has to come down by the difference or it floats above the bed it is in.
CatPoses.POSES = {
	-- Flopped on its side, for a cat that has thrown itself down on the grass
	-- beside a bowl. On open ground this reads fine.
	sleep =  { roll = 74, sink = true },
	-- Curled in a bed, which is NOT the same pose and was the bug. Every cat
	-- mesh in this game is modelled standing, so rolling one 74 degrees inside
	-- a bed gives you a toppled statue with its legs sticking out sideways
	-- over the rim. James called it stiff and upright and he was right.
	--
	-- A rigid mesh cannot fold its legs, so the trick is to stop trying to lay
	-- it flat and instead tip it gently and let it sink: at 24 degrees with an
	-- extra third of a stud of drop, the lower legs go down inside the rim and
	-- what is left above the cushion is a leaning, settled cat.
	curl =   { roll = 24, pitch = -5, sink = true, extraDrop = 0.35 },
	sit =    { pitch = 22 },
	crouch = { pitch = -12, drop = 0.05 },
	stand =  {},
}

-- How far to lower a cat that is lying on its side: how tall it stands, less
-- how far it reaches below its middle once rolled over. A cat is usually a
-- little wider than it is tall, so rolling it raises it slightly and the drop
-- comes out small. Working it out at the angle it actually lies at keeps its
-- side on the bed instead of a tenth of a stud through the grass.
--
-- `standing` is how far the root sits above the model's footing, and `size`
-- is the model's bounding box size. LieDrop reads both off a live model.
function CatPoses.LieDropFor(standing, size, roll)
	local angle = math.rad(roll or 0)
	local width = math.min(size.X, size.Z) -- the tail stretches the other axis
	local lying = size.Y / 2 * math.abs(math.cos(angle)) + width / 2 * math.abs(math.sin(angle))
	return math.clamp(standing - lying, 0, 1.2)
end

function CatPoses.LieDrop(model, root, roll)
	local box, size = model:GetBoundingBox()
	local standing = root.Position.Y - (box.Position.Y - size.Y / 2)
	return CatPoses.LieDropFor(standing, size, roll)
end

-- The CFrame a cat settles into on a spot, given the pose name. `ground` is
-- where it stands before settling (root CFrame, upright). Returns the settled
-- CFrame and the drop that was applied, so a caller can log it.
function CatPoses.Settle(model, root, ground, poseName)
	local pose = CatPoses.POSES[poseName] or CatPoses.POSES.stand
	local drop = pose.sink and CatPoses.LieDrop(model, root, pose.roll) or (pose.drop or 0)
	-- Settling into something soft goes further than resting on top of it
	drop = drop + (pose.extraDrop or 0)
	local settled = ground * CFrame.new(0, -drop, 0)
		* CFrame.Angles(math.rad(pose.pitch or 0), 0, math.rad(pose.roll or 0))
	return settled, drop
end

-- Where a cat's root should sit to rest on a piece of furniture: measured from
-- the piece's own footing plus a share of its height, never a number of studs,
-- because meshes and built furniture are all different heights. `rootAbove`
-- is how far the cat's root rides above its own feet.
function CatPoses.SpotOn(model, rise, rootAbove)
	local box, size = model:GetBoundingBox()
	local footing = box.Position.Y - size.Y / 2
	return Vector3.new(box.Position.X, footing + rootAbove + size.Y * (rise or 0), box.Position.Z), box, size
end

return CatPoses
