local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

-- Create UI ScreenGui
local ui = Instance.new("ScreenGui")
ui.Name = "UI"
ui.ResetOnSpawn = false
ui.Parent = LocalPlayer:WaitForChild("PlayerGui")

-- Wait for server to create RemoteEvents (server owns remote creation)
local remotes = ReplicatedStorage:WaitForChild("RemoteEvents", 10)
if not remotes then
    warn("RemoteEvents folder not found - server may not be running")
    return
end

-- Load shared modules
local Constants = require(ReplicatedStorage.shared.Constants)

-- Load controllers
local UIController = require(script.Parent.Controllers.UIController)
local PlayerController = require(script.Parent.Controllers.PlayerController)
local CameraController = require(script.Parent.Controllers.CameraController)

-- Load UI modules
local BuildMenuUI = require(script.Parent.UI.BuildMenuUI)

-- Initialize controllers
local uiController = UIController.new()
local playerController = PlayerController.new()
local cameraController = CameraController.new()
local buildMenuUI = BuildMenuUI.new()

uiController:Initialize()
playerController:Initialize()
cameraController:Initialize()
buildMenuUI:Initialize(playerController)

-- =============================================
-- REMOTE EVENT HANDLERS (client-side responses)
-- =============================================

remotes:WaitForChild("PlaceTile").OnClientEvent:Connect(function(success, message)
    if success then
        uiController:ShowNotification("Success", "Tile placed successfully!")
    else
        uiController:ShowNotification("Error", message)
    end
end)

remotes:WaitForChild("PlaceEquipment").OnClientEvent:Connect(function(success, message)
    if success then
        uiController:ShowNotification("Success", "Equipment placed!")
    else
        uiController:ShowNotification("Error", message)
    end
end)

remotes:WaitForChild("CleanEquipment").OnClientEvent:Connect(function(success, message)
    if success then
        uiController:ShowNotification("Success", "Equipment cleaned!")
    else
        uiController:ShowNotification("Error", message)
    end
end)

remotes:WaitForChild("MaintainEquipment").OnClientEvent:Connect(function(success, message)
    if success then
        uiController:ShowNotification("Success", "Equipment maintained!")
    else
        uiController:ShowNotification("Error", message)
    end
end)

remotes:WaitForChild("UseEquipment").OnClientEvent:Connect(function(success, message)
    if success then
        uiController:ShowNotification("Success", "Using equipment!")
    else
        uiController:ShowNotification("Error", message)
    end
end)

remotes:WaitForChild("UpdateChallengeProgress").OnClientEvent:Connect(function(challengeType, progress)
    uiController:UpdateChallengeProgress(challengeType, progress)
end)

remotes:WaitForChild("UnlockFloor").OnClientEvent:Connect(function(floor)
    uiController:ShowFloorUnlocked(floor)
    cameraController:SwitchFloor(floor)
end)

remotes:WaitForChild("UpdateMoney").OnClientEvent:Connect(function(amount)
    uiController:UpdateMoney(amount)
end)

remotes:WaitForChild("UpdateLevel").OnClientEvent:Connect(function(level)
    uiController:UpdateLevel(level)
end)

-- Cleanup on player leaving
LocalPlayer.AncestryChanged:Connect(function(_, parent)
    if not parent then
        uiController:Cleanup()
        playerController:Cleanup()
        cameraController:Cleanup()
    end
end)

print("Client initialized")
