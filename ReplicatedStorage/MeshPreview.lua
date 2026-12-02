-- MeshPreview.lua (ModuleScript in ReplicatedStorage)
-- Shows the real 3D model of a flower, cat, butterfly or decoration inside a
-- piece of interface, so a player sees the thing itself rather than a
-- coloured square. Every screen that lists species or shop items uses this.
--
--   local MeshPreview = require(ReplicatedStorage.MeshPreview)
--   local view = MeshPreview.New("flowers", "Petalune", { spin = true })
--   view.Size = UDim2.new(0, 48, 0, 48)
--   view.Parent = card
--
-- If the mesh is missing it falls back to a coloured circle, so a screen
-- never ends up with an empty hole in it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MeshPreview = {}

local PREFIX = {
	flowers = "Flower_", cats = "Cat_", butterflies = "Butterfly_",
	decorations = "Decor_", decor = "Decor_", fairies = "Fairy_", scene = "Scene_",
}

-- Every preview turns on the same shared clock, so a hundred of them cost one
-- connection rather than a hundred
local spinning = {}
local spinConnection = nil

local function startSpinning()
	if spinConnection then
		return
	end
	spinConnection = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local alive = false
		for view, entry in pairs(spinning) do
			if view.Parent and view.Visible then
				alive = true
				entry.model:PivotTo(entry.home * CFrame.Angles(0, now * entry.speed + entry.offset, 0))
			elseif not view.Parent then
				spinning[view] = nil
			end
		end
		if not alive and next(spinning) == nil then
			spinConnection:Disconnect()
			spinConnection = nil
		end
	end)
end

function MeshPreview.AssetName(category, speciesId)
	return (PREFIX[category] or "") .. tostring(speciesId)
end

function MeshPreview.Has(category, speciesId)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local model = assets and assets:FindFirstChild(MeshPreview.AssetName(category, speciesId))
	return model ~= nil and model:IsA("Model")
end

-- options.spin      turn slowly on the spot (default true)
-- options.color     colour for the fallback circle
-- options.yaw       starting turn in degrees
-- options.lift      raise or lower the model in frame, in fractions of its height
function MeshPreview.New(category, speciesId, options)
	options = options or {}
	local view = Instance.new("ViewportFrame")
	view.Name = "Preview_" .. tostring(speciesId)
	view.BackgroundTransparency = 1
	view.BorderSizePixel = 0
	view.Ambient = Color3.fromRGB(190, 182, 174)
	view.LightColor = Color3.fromRGB(255, 250, 240)
	view.LightDirection = Vector3.new(-0.4, -1, -0.6)

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local template = assets and assets:FindFirstChild(MeshPreview.AssetName(category, speciesId))
	if not (template and template:IsA("Model")) then
		-- No mesh for this one, so a soft circle in its colour
		local dot = Instance.new("Frame")
		dot.Size = UDim2.new(0.74, 0, 0.74, 0)
		dot.Position = UDim2.new(0.5, 0, 0.5, 0)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.BackgroundColor3 = options.color or Color3.fromRGB(196, 190, 182)
		dot.BorderSizePixel = 0
		dot.Parent = view
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = dot
		return view
	end

	local model = template:Clone()
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			item.CastShadow = false
		elseif item:IsA("Script") or item:IsA("LocalScript") or item:IsA("ParticleEmitter") or item:IsA("ProximityPrompt") then
			item:Destroy()
		end
	end

	-- Stand it at the origin, feet on the floor of the frame
	local size = model:GetExtentsSize()
	local reach = math.max(size.X, size.Y, size.Z, 0.01)
	model:ScaleTo(model:GetScale() * 4 / reach)
	model:PivotTo(CFrame.new())
	local boxCFrame, boxSize = model:GetBoundingBox()
	model:PivotTo(model:GetPivot() + (Vector3.new(0, boxSize.Y * (options.lift or 0), 0) - boxCFrame.Position))
	model.Parent = view

	local camera = Instance.new("Camera")
	camera.FieldOfView = 36
	-- Far enough back that the tallest side fits, looking slightly down
	local distance = math.max(boxSize.X, boxSize.Y, boxSize.Z) * 1.9 + 2
	camera.CFrame = CFrame.lookAt(Vector3.new(0, boxSize.Y * 0.28, distance), Vector3.new(0, 0, 0))
	camera.Parent = view
	view.CurrentCamera = camera

	if options.spin ~= false then
		spinning[view] = {
			model = model,
			home = model:GetPivot(),
			speed = 0.5,
			offset = math.rad(options.yaw or 0) + (tostring(speciesId):len() % 7) * 0.5,
		}
		startSpinning()
	elseif options.yaw then
		model:PivotTo(model:GetPivot() * CFrame.Angles(0, math.rad(options.yaw), 0))
	end

	return view
end

-- A preview of an undiscovered species: the right shape, blacked out
function MeshPreview.Silhouette(category, speciesId)
	local view = MeshPreview.New(category, speciesId, { spin = false, yaw = 25 })
	for _, item in ipairs(view:GetDescendants()) do
		if item:IsA("BasePart") then
			item.Color = Color3.fromRGB(96, 92, 100)
			item.Material = Enum.Material.SmoothPlastic
			item.Reflectance = 0
		elseif item:IsA("Frame") then
			item.BackgroundColor3 = Color3.fromRGB(150, 145, 140)
		end
	end
	return view
end

return MeshPreview
