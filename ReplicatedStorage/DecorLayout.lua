-- DecorLayout.lua (ReplicatedStorage)
-- Free placement of decorations anywhere on the lot. Replaced the 10 by 10
-- front yard grid on December 2 at James's direction: a decoration now has
-- a position in studs in lot space (x across, z away from the street), any
-- rotation in steps of 15 degrees, and a footprint in studs. It may go
-- anywhere on the cleared land that is not the cottage, a plot, the tree,
-- the pond, the bench, the well, the sign or the patch, and may not overlap
-- another decoration. The server and the client both use this module, so
-- the ghost's colour and the server's refusal always agree.
--
-- Obstacles are read off the lot model itself (bounding boxes of the named
-- fixtures), so anything built on a lot later is respected without a list
-- to keep up to date.

local DecorLayout = {}

-- Studs per footprint unit. A "1 x 1" decoration is this wide. The old grid
-- was 1.8 studs a tile, which made everything tiny next to a character.
DecorLayout.Unit = 3.2
DecorLayout.Fill = 0.95          -- How much of the footprint the mesh fills
DecorLayout.RotationStep = 15
DecorLayout.Margin = 0.3         -- Breathing room between pieces, studs
DecorLayout.EdgeInset = 1.2      -- Keep off the hedge and the front fence

-- Things on a lot that decorations keep out of. Matched by name prefix
-- against the lot's children and the Yard folder's children.
DecorLayout.FixtureNames = {
	"Cottage", "Tree", "Pond", "Bench", "Lantern", "GardenWell", "RainBarrel",
	"LandSign", "WildflowerPatch", "Gate", "Mailbox", "Path", "Step",
}

-- Footprint in studs, before rotation. Reads the database's gridSize.
function DecorLayout.Footprint(decoData)
	local size = decoData and decoData.gridSize or {}
	local w = size.width or size[1] or 1
	local d = size.depth or size[2] or 1
	return w * DecorLayout.Unit, d * DecorLayout.Unit
end

function DecorLayout.ValidRotation(rotation)
	if type(rotation) ~= "number" or rotation ~= rotation then
		return false
	end
	local step = DecorLayout.RotationStep
	return rotation >= 0 and rotation < 360 and math.abs(rotation / step - math.floor(rotation / step + 0.5)) < 1e-6
end

-- The placeable rectangle of the lot in lot space, given the cleared depth
function DecorLayout.Bounds(lotConfig, backZ)
	local inset = DecorLayout.EdgeInset
	return {
		minX = -lotConfig.Width / 2 + inset,
		maxX = lotConfig.Width / 2 - inset,
		minZ = inset,
		maxZ = backZ - inset,
	}
end

------------------------------------------------------------------------
-- Rotated rectangles
-- A rect is { x, z, w, d, rot } with x, z the centre, w along the piece's
-- own X, d along its own Z, rot in degrees about Y.
------------------------------------------------------------------------

local function corners(rect)
	local c, s = math.cos(math.rad(rect.rot or 0)), math.sin(math.rad(rect.rot or 0))
	local hw, hd = rect.w / 2, rect.d / 2
	local out = {}
	for _, p in ipairs({ { -hw, -hd }, { hw, -hd }, { hw, hd }, { -hw, hd } }) do
		-- Rotation about Y in Roblox turns +X toward -Z for a positive angle
		table.insert(out, { rect.x + p[1] * c + p[2] * s, rect.z - p[1] * s + p[2] * c })
	end
	return out
end

local function project(points, ax, az)
	local lo, hi = math.huge, -math.huge
	for _, p in ipairs(points) do
		local v = p[1] * ax + p[2] * az
		lo, hi = math.min(lo, v), math.max(hi, v)
	end
	return lo, hi
end

-- Separating axis test between two rotated rectangles, with a margin
function DecorLayout.Overlaps(a, b, margin)
	margin = margin or 0
	local ca, cb = corners(a), corners(b)
	local axes = {}
	for _, cs in ipairs({ ca, cb }) do
		for i = 1, 2 do
			local p, q = cs[i], cs[i + 1]
			local ex, ez = q[1] - p[1], q[2] - p[2]
			local len = math.sqrt(ex * ex + ez * ez)
			if len > 1e-6 then
				-- The edge's normal
				table.insert(axes, { -ez / len, ex / len })
			end
		end
	end
	for _, axis in ipairs(axes) do
		local alo, ahi = project(ca, axis[1], axis[2])
		local blo, bhi = project(cb, axis[1], axis[2])
		if ahi + margin <= blo or bhi + margin <= alo then
			return false
		end
	end
	return true
end

function DecorLayout.Inside(rect, bounds)
	for _, p in ipairs(corners(rect)) do
		if p[1] < bounds.minX or p[1] > bounds.maxX or p[2] < bounds.minZ or p[2] > bounds.maxZ then
			return false
		end
	end
	return true
end

------------------------------------------------------------------------
-- Obstacles from the lot model
------------------------------------------------------------------------

local function nameMatches(name)
	for _, prefix in ipairs(DecorLayout.FixtureNames) do
		if name:sub(1, #prefix) == prefix then
			return true
		end
	end
	return false
end

local function boxOf(instance)
	if instance:IsA("Model") then
		local cf, size = instance:GetBoundingBox()
		return cf, size
	elseif instance:IsA("BasePart") then
		return instance.CFrame, instance.Size
	end
	return nil
end

-- Axis-aligned rects in lot space for every fixture and plot on the lot.
-- `lotCFrame` is WorldConfig.GetLotCFrame(lotIndex).
function DecorLayout.Obstacles(lotModel, lotCFrame, plotSize)
	local rects = {}
	local function add(instance, pad)
		local cf, size = boxOf(instance)
		if not cf then
			return
		end
		-- The lot frame is a yaw only, so the world box's horizontal extent
		-- is a fair stand-in for the lot space box
		local localPos = lotCFrame:PointToObjectSpace(cf.Position)
		local rotated = lotCFrame:ToObjectSpace(cf)
		local look = rotated.LookVector
		local alongZ = math.abs(look.Z) >= math.abs(look.X)
		local w = alongZ and size.X or size.Z
		local d = alongZ and size.Z or size.X
		table.insert(rects, { x = localPos.X, z = localPos.Z, w = w + 2 * (pad or 0), d = d + 2 * (pad or 0), rot = 0, name = instance.Name })
	end
	local function scan(folder, pad)
		for _, child in ipairs(folder:GetChildren()) do
			if nameMatches(child.Name) then
				add(child, pad)
			end
		end
	end
	scan(lotModel, 0.4)
	local yard = lotModel:FindFirstChild("Yard")
	if yard then
		scan(yard, 0.4)
	end
	-- Every plot square on the lot, locked ones included, with a path's
	-- width around it so the squares stay walkable
	local plots = lotModel:FindFirstChild("Plots")
	for _, plot in ipairs(plots and plots:GetChildren() or {}) do
		if plot:IsA("BasePart") then
			local localPos = lotCFrame:PointToObjectSpace(plot.Position)
			local s = (plotSize or 5.5) + 1.2
			table.insert(rects, { x = localPos.X, z = localPos.Z, w = s, d = s, rot = 0, name = plot.Name })
		end
	end
	return rects
end

------------------------------------------------------------------------
-- The check
------------------------------------------------------------------------

-- Returns ok, reason. `placed` is a list of { id, x, z, rotation, w, d }
-- (w, d in studs, unrotated), `candidate` is { x, z, rotation, w, d }.
function DecorLayout.Fits(candidate, placed, obstacles, bounds, ignoreId)
	local rect = { x = candidate.x, z = candidate.z, w = candidate.w, d = candidate.d, rot = candidate.rotation or 0 }
	if not DecorLayout.Inside(rect, bounds) then
		return false, "That is off your land."
	end
	for _, ob in ipairs(obstacles or {}) do
		if DecorLayout.Overlaps(rect, ob, 0) then
			local what = ob.name or "something"
			if what:sub(1, 4) == "Plot" then
				what = "a flower square"
			elseif what:sub(1, 7) == "Cottage" then
				what = "the cottage"
			else
				what = what:gsub("(%l)(%u)", "%1 %2"):lower()
			end
			return false, "Too close to " .. what .. "."
		end
	end
	for _, other in ipairs(placed or {}) do
		if other.id ~= ignoreId then
			local orect = { x = other.x, z = other.z, w = other.w, d = other.d, rot = other.rotation or 0 }
			if DecorLayout.Overlaps(rect, orect, DecorLayout.Margin) then
				return false, "Overlaps another decoration."
			end
		end
	end
	return true
end

-- Where an old grid placement sits in the new world, so nothing bought
-- before December 2 goes missing. Centre of its tiles.
function DecorLayout.FromGrid(decorConfig, gridX, gridZ, gridSize, rotation)
	local w = gridSize and (gridSize.width or gridSize[1]) or 1
	local d = gridSize and (gridSize.depth or gridSize[2]) or 1
	if rotation == 90 or rotation == 270 then
		w, d = d, w
	end
	return decorConfig.OriginX + (gridX + w / 2) * decorConfig.Tile,
		decorConfig.OriginZ + (gridZ + d / 2) * decorConfig.Tile
end

return DecorLayout
