-- GardenJuice.client.lua (StarterPlayerScripts)
-- The small things that make a garden action feel like something, drawn on
-- this player's own device:
--
--   harvest   the flower leaps off the plot, spins and shrinks away before
--             the server has even cleared it, so the pick lands on the tap
--   ready     the beacon over a ready flower breathes, so it reads as alive
--             from across the garden rather than as a neon pole
--
-- The sparkles, soil and sounds come from the server through WorldCues, so
-- a visitor standing in the garden sees the same burst.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

------------------------------------------------------------------------
-- The harvest pop
------------------------------------------------------------------------

local function popFlower(plotPart)
	local view = plotPart:FindFirstChild("FlowerView")
	if not view then
		return
	end
	-- Fired when the prompt goes, which is before the server has agreed, so a
	-- refused harvest used to lift a ghost off a flower that is still there.
	-- The server is still the only thing that pays; this is just so the hands
	-- and the eyes agree.
	local stage = plotPart:GetAttribute("Stage")
	if stage ~= nil and stage ~= "Harvestable" then
		return
	end
	local ghost = Instance.new("Model")
	ghost.Name = "HarvestPop"
	for _, item in ipairs(view:GetChildren()) do
		if item.Name ~= "ReadyBeacon" then
			local copy = item:Clone()
			for _, inner in ipairs(copy:GetDescendants()) do
				if inner:IsA("ParticleEmitter") or inner:IsA("PointLight") or inner:IsA("Light") then
					inner:Destroy()
				end
			end
			if copy:IsA("ParticleEmitter") or copy:IsA("PointLight") then
				copy:Destroy()
			else
				copy.Parent = ghost
			end
		end
	end
	if #ghost:GetChildren() == 0 then
		ghost:Destroy()
		return
	end
	for _, part in ipairs(ghost:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Anchored = true
		end
	end
	ghost.Parent = Workspace
	local pivot = ghost:GetPivot()
	local start = os.clock()
	local connection
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if t > 0.5 or not ghost.Parent then
			connection:Disconnect()
			ghost:Destroy()
			return
		end
		local k = t / 0.5
		-- Up fast, then on up more slowly while it shrinks, with a half turn
		local lift = 2.4 * (1 - (1 - k) * (1 - k))
		local scale = k < 0.25 and (1 + k * 0.8) or math.max(1.2 * (1 - (k - 0.25) / 0.75), 0.02)
		ghost:PivotTo(pivot * CFrame.new(0, lift, 0) * CFrame.Angles(0, k * math.pi, math.rad(k * 20)))
		pcall(function()
			ghost:ScaleTo(scale)
		end)
	end)
end

ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who ~= player or prompt.Name ~= "PlotActionPrompt" then
		return
	end
	if prompt:GetAttribute("Action") == "Harvest" then
		local plotPart = prompt.Parent
		if plotPart and plotPart:IsA("BasePart") and plotPart:GetAttribute("CanHarvest") then
			popFlower(plotPart)
		end
	end
end)

------------------------------------------------------------------------
-- Breathing beacons
------------------------------------------------------------------------

local beacons = {}

local function watch(part)
	if part:IsA("BasePart") and part.Name == "ReadyBeacon" then
		beacons[part] = os.clock() + math.random()
	end
end

task.spawn(function()
	local world = Workspace:WaitForChild("CatBloomWorld", 60)
	local lots = world and world:WaitForChild("GardenLots", 60)
	if not lots then
		return
	end
	for _, item in ipairs(lots:GetDescendants()) do
		watch(item)
	end
	lots.DescendantAdded:Connect(watch)
	lots.DescendantRemoving:Connect(function(item)
		beacons[item] = nil
	end)
end)

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for part, offset in pairs(beacons) do
		if part.Parent then
			part.Transparency = 0.66 + math.sin((now + offset) * 2.2) * 0.12
		else
			beacons[part] = nil
		end
	end
end)
