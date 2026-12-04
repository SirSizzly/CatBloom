-- ViewLimits
--
-- Two small things about how much of the world you get to see and where you
-- are allowed to walk.
--
-- The camera: Roblox lets you pull back 400 studs by default, which from a
-- garden shows the whole village, the seams between the lots and the empty
-- ground past the countryside. The game is meant to be read at the height of
-- a cat. Capped at a distance that still lets you see your own garden end to
-- end and no further.
--
-- Barriers: an admin testing the place should not be stopped by the invisible
-- walls. Collision is the local player's own business, so this is the right
-- side to do it on. It only ever runs for a player the server has marked.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

local MAX_ZOOM = 34
local MIN_ZOOM = 6

local function applyZoom()
	player.CameraMaxZoomDistance = MAX_ZOOM
	player.CameraMinZoomDistance = MIN_ZOOM
	local camera = Workspace.CurrentCamera
	if camera and player.Character then
		local head = player.Character:FindFirstChild("Head")
		if head and (camera.CFrame.Position - head.Position).Magnitude > MAX_ZOOM + 2 then
			-- Already pulled further back than the new cap, so bring it in
			-- rather than leaving them staring at the map until they scroll
			camera.CFrame = CFrame.lookAt(
				head.Position + (camera.CFrame.Position - head.Position).Unit * MAX_ZOOM,
				head.Position)
		end
	end
end

applyZoom()
player.CharacterAdded:Connect(function()
	task.wait(0.2)
	applyZoom()
end)

------------------------------------------------------------------------
-- Admin: walk anywhere
------------------------------------------------------------------------

local function freeTheWalls()
	local world = Workspace:FindFirstChild("CatBloomWorld")
	local barriers = world and world:FindFirstChild("Barriers")
	if not barriers then
		return
	end
	for _, d in ipairs(barriers:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
		end
	end
	-- Anything added later, same treatment
	barriers.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			d.CanCollide = false
		end
	end)
end

local function watchAdmin()
	if player:GetAttribute("Admin") then
		freeTheWalls()
	end
end

watchAdmin()
player:GetAttributeChangedSignal("Admin"):Connect(watchAdmin)
