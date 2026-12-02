-- CompanionWear.server.lua (ServerScriptService)
-- Dresses the companion cat. Owns the wardrobe in data.companionWear
-- ({ owned = { id = true }, equipped = { head = id, neck = id } }), sells
-- items for Dewdrops, and builds the worn parts onto whichever companion
-- is out. CompanionCat calls _G.DressCompanion when it builds the cat;
-- equipping re-dresses the live one in place.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ServerStorage:WaitForChild("CompanionWearConfig"))
local CatDatabase = require(ServerStorage:WaitForChild("CatDatabase"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remoteFunction(name)
	local found = Remotes:FindFirstChild(name) or Instance.new("RemoteFunction")
	found.Name = name
	found.Parent = Remotes
	return found
end
local GetWear = remoteFunction("GetCompanionWear")
local BuyWear = remoteFunction("BuyCompanionWear")
local EquipWear = remoteFunction("EquipCompanionWear")

local function wearFor(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return nil
	end
	data.companionWear = Config.Normalise(data.companionWear, data.inventory and data.inventory.cosmetics)
	return data.companionWear, data
end

-- The companion model out in the world for this player, if any
local function companionOf(player)
	local folder = Workspace:FindFirstChild("Companions")
	if not folder then
		return nil
	end
	for _, model in ipairs(folder:GetChildren()) do
		if model:GetAttribute("OwnerUserId") == player.UserId then
			return model
		end
	end
	return nil
end

-- Builds the equipped items onto a companion. `frame` is the cat's shape
-- in root space (see CompanionWearConfig); CompanionCat stores it on the
-- model as attributes so a re-dress can read it back.
local function dress(model, root, frame, equipped)
	for _, child in ipairs(model:GetChildren()) do
		if child.Name:sub(1, 5) == "Wear_" then
			child:Destroy()
		end
	end
	if not frame then
		return
	end
	for _, slot in ipairs(Config.SLOTS) do
		local id = equipped[slot]
		if id then
			local item = Config.Build(id, frame)
			if item then
				for _, part in ipairs(item:GetDescendants()) do
					if part:IsA("BasePart") then
						part.CFrame = root.CFrame * part.CFrame
						local weld = Instance.new("WeldConstraint")
						weld.Part0 = root
						weld.Part1 = part
						weld.Parent = part
					end
				end
				item.Parent = model
			end
		end
	end
end

_G.DressCompanion = function(player, model, root, frame)
	local wear = wearFor(player)
	if not wear then
		return
	end
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("WearSize", frame.size)
	model:SetAttribute("WearTop", frame.top)
	dress(model, root, frame, wear.equipped)
end

local function redress(player)
	local model = companionOf(player)
	local wear = wearFor(player)
	if not model or not wear or not model.PrimaryPart then
		return
	end
	local size, top = model:GetAttribute("WearSize"), model:GetAttribute("WearTop")
	if typeof(size) ~= "Vector3" or type(top) ~= "number" then
		return
	end
	dress(model, model.PrimaryPart, { size = size, top = top }, wear.equipped)
end

local function stateFor(player)
	local wear, data = wearFor(player)
	if not wear then
		return nil
	end
	local items = {}
	for _, item in ipairs(Config.ITEMS) do
		table.insert(items, {
			id = item.id, slot = item.slot, name = item.name, line = item.line,
			dewdrops = item.dewdrops, tier = item.tier,
			rewardFrom = item.reward and item.reward.from or nil,
			owned = wear.owned[item.id] == true,
			equipped = wear.equipped[item.slot] == item.id,
		})
	end
	return {
		items = items,
		equipped = { head = wear.equipped.head, neck = wear.equipped.neck },
		dewdrops = data.currency and data.currency.dewdrops or 0,
		companion = data.companionCat,
		companionName = data.companionCat and CatDatabase.GetById(data.companionCat) and CatDatabase.GetById(data.companionCat).name or nil,
	}
end

-- The museum calls this when a wing milestone hands out a cosmetic, so the
-- cat can wear it straight away and the player hears where to find it
_G.CompanionWearGranted = function(player, cosmetic)
	local wear = wearFor(player)
	if not wear then
		return
	end
	local id = Config.GRANTS[cosmetic]
	if not id then
		for _, item in ipairs(Config.ITEMS) do
			if item.reward and item.reward.cosmetic == cosmetic then
				id = item.id
			end
		end
	end
	local item = id and Config.Get(id)
	if not item then
		return
	end
	wear.owned[item.id] = true
	if _G.Notify then
		_G.Notify(player, {
			type = "success", title = "New outfit for your cat: " .. item.name,
			message = "Put it on at the cat bed in your cottage.", priority = "Normal",
		})
	end
end

GetWear.OnServerInvoke = function(player)
	return stateFor(player)
end

BuyWear.OnServerInvoke = function(player, id)
	if _G.RateCheck and not _G.RateCheck(player, "BuyCompanionWear") then
		return { success = false, message = "One moment." }
	end
	local wear, data = wearFor(player)
	if not wear then
		return { success = false, message = "Your wardrobe is still loading." }
	end
	local ok, result = Config.CanBuy(wear, id, data.currency and data.currency.dewdrops or 0)
	if not ok then
		return { success = false, message = result }
	end
	local item = result
	if not _G.PlayerData.RemoveCurrency(player, "dewdrops", item.dewdrops) then
		return { success = false, message = "Not enough Dewdrops." }
	end
	wear.owned[item.id] = true
	-- Bought is worn: the whole point of buying it is seeing it
	Config.Equip(wear, item.slot, item.id)
	redress(player)
	if _G.LogAnalytics then
		_G.LogAnalytics("CompanionWearBought", player, { id = item.id, dewdrops = item.dewdrops })
	end
	if _G.AchievementCheck and _G.AchievementCheck.Increment then
		_G.AchievementCheck.Increment(player, "companionWearOwned", 1)
	end
	_G.PlayerData.SaveData(player)
	return { success = true, state = stateFor(player), message = item.name .. " is yours." }
end

EquipWear.OnServerInvoke = function(player, slot, id)
	if _G.RateCheck and not _G.RateCheck(player, "EquipCompanionWear") then
		return { success = false, message = "One moment." }
	end
	local wear = wearFor(player)
	if not wear then
		return { success = false, message = "Your wardrobe is still loading." }
	end
	if id ~= nil and type(id) ~= "string" then
		return { success = false, message = "That does not go there." }
	end
	local ok, reason = Config.Equip(wear, slot, id)
	if not ok then
		return { success = false, message = reason }
	end
	redress(player)
	return { success = true, state = stateFor(player) }
end

print("[CompanionWear] Ready")
