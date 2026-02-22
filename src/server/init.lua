local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Constants = require(ReplicatedStorage.shared.Constants)

-- Load and register core systems
local CoreRegistry = require(script.Parent.server.Core.CoreRegistry)

-- Load all core systems
local systems = {
    DataManager = require(script.Parent.server.Core.DataManager),
    TileSystem = require(script.Parent.server.Core.TileSystem),
    MembershipSystem = require(script.Parent.server.Core.MembershipSystem),
    EquipmentSystem = require(script.Parent.server.Core.EquipmentSystem),
    ChallengeSystem = require(script.Parent.server.Core.ChallengeSystem),
    ProgressionSystem = require(script.Parent.server.Core.ProgressionSystem),
    StaffSystem = require(script.Parent.server.Core.StaffSystem),
    RevenueSystem = require(script.Parent.server.Core.RevenueSystem)
}

-- Register all systems
for systemName, system in pairs(systems) do
    CoreRegistry:Register(systemName, system)
end

-- Initialize all systems
CoreRegistry:Initialize()

-- Create server-side RemoteEvents folder and events
local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
if not remotes then
    remotes = Instance.new("Folder")
    remotes.Name = "RemoteEvents"
    remotes.Parent = ReplicatedStorage
end

local remoteEventNames = {
    "PlaceTile",
    "PlaceEquipment",
    "RemoveEquipment",
    "CleanEquipment",
    "MaintainEquipment",
    "UseEquipment",
    "StopUsingEquipment",
    "UpdateChallengeProgress",
    "UnlockFloor",
    "UpdateMoney",
    "UpdateLevel",
    "HireStaff",
    "FireStaff",
    "PurchaseTile",
    "PurchaseEquipment",
    "RequestBuildData"
}

for _, eventName in ipairs(remoteEventNames) do
    if not remotes:FindFirstChild(eventName) then
        local event = Instance.new("RemoteEvent")
        event.Name = eventName
        event.Parent = remotes
    end
end

-- =============================================
-- SERVER-SIDE REMOTE EVENT HANDLERS
-- =============================================

-- PlaceTile: Player requests to place a tile
remotes.PlaceTile.OnServerEvent:Connect(function(player, tileType, position, floor)
    local dataManager = CoreRegistry:GetSystem("DataManager")
    local tileSystem = CoreRegistry:GetSystem("TileSystem")
    local playerData = dataManager:GetPlayerData(player)

    if not playerData then
        remotes.PlaceTile:FireClient(player, false, "Player data not found")
        return
    end

    -- Check if player can afford the tile
    local template = tileSystem:GetTileTemplate(tileType)
    if not template then
        remotes.PlaceTile:FireClient(player, false, "Invalid tile type")
        return
    end

    if playerData.money < template.baseCost then
        remotes.PlaceTile:FireClient(player, false, "Not enough money")
        return
    end

    -- Check floor is unlocked
    if not table.find(playerData.unlockedFloors, floor) then
        remotes.PlaceTile:FireClient(player, false, "Floor not unlocked")
        return
    end

    -- Check position isn't already occupied
    local existingTile = tileSystem:GetTileAtPosition(position, floor)
    if existingTile then
        remotes.PlaceTile:FireClient(player, false, "Position already occupied")
        return
    end

    -- Deduct cost and create tile
    dataManager:IncrementValue(player, "money", -template.baseCost)
    local tile = tileSystem:CreateTile(tileType, position, floor)

    if tile then
        -- Track owned tiles
        table.insert(playerData.ownedTiles, tile.id)
        dataManager:UpdateValue(player, "ownedTiles", playerData.ownedTiles)

        remotes.PlaceTile:FireClient(player, true, "Tile placed!")
        remotes.UpdateMoney:FireClient(player, playerData.money)

        -- Update challenge progress
        local challengeSystem = CoreRegistry:GetSystem("ChallengeSystem")
        if challengeSystem then
            challengeSystem:UpdateChallengeProgress(player, "tile_placed", 1)
        end
    else
        -- Refund on failure
        dataManager:IncrementValue(player, "money", template.baseCost)
        remotes.PlaceTile:FireClient(player, false, "Failed to create tile")
    end
end)

-- PlaceEquipment: Player places equipment on a tile
remotes.PlaceEquipment.OnServerEvent:Connect(function(player, tileId, equipmentType)
    local dataManager = CoreRegistry:GetSystem("DataManager")
    local tileSystem = CoreRegistry:GetSystem("TileSystem")
    local playerData = dataManager:GetPlayerData(player)

    if not playerData then return end

    -- Check cost
    local eqConfig = Constants.EQUIPMENT[equipmentType]
    if not eqConfig then
        remotes.PlaceEquipment:FireClient(player, false, "Invalid equipment type")
        return
    end

    if playerData.money < eqConfig.baseCost then
        remotes.PlaceEquipment:FireClient(player, false, "Not enough money")
        return
    end

    -- Place equipment on tile
    local success, message = tileSystem:PlaceEquipment(tileId, equipmentType)
    if success then
        dataManager:IncrementValue(player, "money", -eqConfig.baseCost)
        remotes.PlaceEquipment:FireClient(player, true, "Equipment placed!")
        remotes.UpdateMoney:FireClient(player, playerData.money)

        -- Update challenge progress
        local challengeSystem = CoreRegistry:GetSystem("ChallengeSystem")
        if challengeSystem then
            challengeSystem:UpdateChallengeProgress(player, "equipment_placed", 1)
        end
    else
        remotes.PlaceEquipment:FireClient(player, false, message)
    end
end)

-- RemoveEquipment: Player removes equipment
remotes.RemoveEquipment.OnServerEvent:Connect(function(player, tileId)
    local tileSystem = CoreRegistry:GetSystem("TileSystem")
    local success, message = tileSystem:RemoveEquipment(tileId)
    remotes.RemoveEquipment:FireClient(player, success, message)
end)

-- CleanEquipment: Player cleans equipment
remotes.CleanEquipment.OnServerEvent:Connect(function(player, equipmentId)
    local equipmentSystem = CoreRegistry:GetSystem("EquipmentSystem")
    local dataManager = CoreRegistry:GetSystem("DataManager")
    local playerData = dataManager:GetPlayerData(player)

    if not playerData then return end

    local equipment = equipmentSystem:GetEquipmentData(equipmentId)
    if not equipment then
        remotes.CleanEquipment:FireClient(player, false, "Equipment not found")
        return
    end

    local cleanCost = Constants.EQUIPMENT[equipment.type] and Constants.EQUIPMENT[equipment.type].cleaningCost or 50
    if playerData.money < cleanCost then
        remotes.CleanEquipment:FireClient(player, false, "Not enough money")
        return
    end

    local success, message = equipmentSystem:CleanEquipment(equipmentId)
    if success then
        dataManager:IncrementValue(player, "money", -cleanCost)
        remotes.CleanEquipment:FireClient(player, true, "Equipment cleaned!")
        remotes.UpdateMoney:FireClient(player, playerData.money)

        local challengeSystem = CoreRegistry:GetSystem("ChallengeSystem")
        if challengeSystem then
            challengeSystem:UpdateChallengeProgress(player, "equipment_cleaned", 1)
        end
    else
        remotes.CleanEquipment:FireClient(player, false, message)
    end
end)

-- MaintainEquipment: Player maintains equipment
remotes.MaintainEquipment.OnServerEvent:Connect(function(player, equipmentId)
    local equipmentSystem = CoreRegistry:GetSystem("EquipmentSystem")
    local dataManager = CoreRegistry:GetSystem("DataManager")
    local playerData = dataManager:GetPlayerData(player)

    if not playerData then return end

    local equipment = equipmentSystem:GetEquipmentData(equipmentId)
    if not equipment then
        remotes.MaintainEquipment:FireClient(player, false, "Equipment not found")
        return
    end

    local maintCost = Constants.EQUIPMENT[equipment.type] and Constants.EQUIPMENT[equipment.type].maintenanceCost or 100
    if playerData.money < maintCost then
        remotes.MaintainEquipment:FireClient(player, false, "Not enough money")
        return
    end

    local success, message = equipmentSystem:MaintainEquipment(equipmentId)
    if success then
        dataManager:IncrementValue(player, "money", -maintCost)
        remotes.MaintainEquipment:FireClient(player, true, "Equipment maintained!")
        remotes.UpdateMoney:FireClient(player, playerData.money)

        local challengeSystem = CoreRegistry:GetSystem("ChallengeSystem")
        if challengeSystem then
            challengeSystem:UpdateChallengeProgress(player, "equipment_maintained", 1)
        end
    else
        remotes.MaintainEquipment:FireClient(player, false, message)
    end
end)

-- UseEquipment: Player uses equipment
remotes.UseEquipment.OnServerEvent:Connect(function(player, equipmentId)
    local equipmentSystem = CoreRegistry:GetSystem("EquipmentSystem")
    local success, message = equipmentSystem:UseEquipment(equipmentId, player.UserId)

    if success then
        remotes.UseEquipment:FireClient(player, true, "Using equipment!")

        -- Award XP for using equipment
        local equipment = equipmentSystem:GetEquipmentData(equipmentId)
        if equipment then
            local eqConfig = Constants.EQUIPMENT[equipment.type]
            if eqConfig and eqConfig.xpReward then
                local progressionSystem = CoreRegistry:GetSystem("ProgressionSystem")
                if progressionSystem then
                    progressionSystem:AwardXP(player, eqConfig.xpReward)
                end
            end
        end
    else
        remotes.UseEquipment:FireClient(player, false, message)
    end
end)

-- UnlockFloor: Player requests floor unlock
remotes.UnlockFloor.OnServerEvent:Connect(function(player, floor)
    local progressionSystem = CoreRegistry:GetSystem("ProgressionSystem")
    local canUnlock = progressionSystem:CanUnlockFloor(player, floor)

    if canUnlock then
        local success = progressionSystem:UnlockFloor(player, floor)
        if success then
            local dataManager = CoreRegistry:GetSystem("DataManager")
            local playerData = dataManager:GetPlayerData(player)
            remotes.UnlockFloor:FireClient(player, floor)
            remotes.UpdateMoney:FireClient(player, playerData.money)
        end
    end
end)

-- HireStaff: Player hires staff
remotes.HireStaff.OnServerEvent:Connect(function(player, staffType)
    local staffSystem = CoreRegistry:GetSystem("StaffSystem")
    local dataManager = CoreRegistry:GetSystem("DataManager")
    local playerData = dataManager:GetPlayerData(player)

    if not playerData then return end

    local staffConfig = Constants.STAFF[staffType]
    if not staffConfig then return end

    if playerData.money < staffConfig.hireCost then return end

    local staff = staffSystem:HireStaff(player, staffType)
    if staff then
        dataManager:IncrementValue(player, "money", -staffConfig.hireCost)
        remotes.UpdateMoney:FireClient(player, playerData.money)
    end
end)

-- FireStaff: Player fires staff
remotes.FireStaff.OnServerEvent:Connect(function(player, staffId)
    local staffSystem = CoreRegistry:GetSystem("StaffSystem")
    staffSystem:FireStaff(staffId)
end)

-- RequestBuildData: Client requests available tiles/equipment info
remotes.RequestBuildData.OnServerEvent:Connect(function(player)
    local dataManager = CoreRegistry:GetSystem("DataManager")
    local playerData = dataManager:GetPlayerData(player)

    local buildData = {
        tileTypes = {"FLOOR", "CARDIO_AREA", "STRENGTH_AREA", "WALL"},
        equipmentTypes = {"TREADMILL", "WEIGHT_BENCH", "ELLIPTICAL"},
        money = playerData and playerData.money or 0,
        level = playerData and playerData.level or 1
    }
    remotes.RequestBuildData:FireClient(player, buildData)
end)

-- =============================================
-- PLAYER JOIN / LEAVE
-- =============================================

game.Players.PlayerAdded:Connect(function(player)
    local dataManager = CoreRegistry:GetSystem("DataManager")
    if dataManager then
        local playerData = dataManager:LoadPlayerData(player)

        -- Send initial UI state
        if playerData then
            remotes.UpdateMoney:FireClient(player, playerData.money)
            remotes.UpdateLevel:FireClient(player, playerData.level)
        end

        -- Generate initial challenges
        local challengeSystem = CoreRegistry:GetSystem("ChallengeSystem")
        if challengeSystem then
            challengeSystem:GenerateDailyChallenges(player)
        end
    end
end)

game.Players.PlayerRemoving:Connect(function(player)
    local dataManager = CoreRegistry:GetSystem("DataManager")
    if dataManager then
        dataManager:SavePlayerData(player)
    end
end)
