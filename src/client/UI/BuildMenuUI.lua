local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Constants = require(ReplicatedStorage.shared.Constants)

local BuildMenuUI = {}
BuildMenuUI.__index = BuildMenuUI

-- Private variables
local screenGui
local mainFrame
local tilePanel
local equipmentPanel
local isVisible = false
local playerController = nil

-- Tile type display info
local TILE_INFO = {
    FLOOR = { name = "Floor", cost = 100, color = Color3.fromRGB(200, 200, 200), desc = "Basic walkable floor" },
    CARDIO_AREA = { name = "Cardio Area", cost = 500, color = Color3.fromRGB(255, 200, 200), desc = "Place cardio equipment" },
    STRENGTH_AREA = { name = "Strength Area", cost = 500, color = Color3.fromRGB(200, 200, 255), desc = "Place strength equipment" },
    WALL = { name = "Wall", cost = 200, color = Color3.fromRGB(150, 150, 150), desc = "Non-walkable wall" }
}

-- Equipment display info
local EQUIPMENT_INFO = {
    TREADMILL = { name = "Treadmill", cost = 1000, color = Color3.fromRGB(255, 100, 100), desc = "Cardio - Popularity: High" },
    WEIGHT_BENCH = { name = "Weight Bench", cost = 800, color = Color3.fromRGB(100, 100, 255), desc = "Strength - Affordable" },
    ELLIPTICAL = { name = "Elliptical", cost = 1200, color = Color3.fromRGB(100, 255, 100), desc = "Cardio - Best satisfaction" }
}

function BuildMenuUI.new()
    local self = setmetatable({}, BuildMenuUI)
    return self
end

function BuildMenuUI:Initialize(controller)
    playerController = controller

    -- Create main screen GUI
    screenGui = Instance.new("ScreenGui")
    screenGui.Name = "BuildMenuUI"
    screenGui.ResetOnSpawn = false
    screenGui.DisplayOrder = 10
    screenGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

    -- Create main frame (bottom bar style)
    mainFrame = Instance.new("Frame")
    mainFrame.Name = "MainFrame"
    mainFrame.Size = UDim2.new(0.6, 0, 0.35, 0)
    mainFrame.Position = UDim2.new(0.2, 0, 0.62, 0)
    mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    mainFrame.BackgroundTransparency = 0.1
    mainFrame.BorderSizePixel = 0
    mainFrame.Parent = screenGui

    -- Corner rounding
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = mainFrame

    -- Create title bar
    local titleBar = Instance.new("Frame")
    titleBar.Name = "TitleBar"
    titleBar.Size = UDim2.new(1, 0, 0.12, 0)
    titleBar.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    titleBar.BorderSizePixel = 0
    titleBar.Parent = mainFrame

    local titleCorner = Instance.new("UICorner")
    titleCorner.CornerRadius = UDim.new(0, 12)
    titleCorner.Parent = titleBar

    local titleLabel = Instance.new("TextLabel")
    titleLabel.Size = UDim2.new(0.8, 0, 1, 0)
    titleLabel.Position = UDim2.new(0.02, 0, 0, 0)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = "Build Menu  [B to close]"
    titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    titleLabel.TextScaled = true
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.Parent = titleBar

    -- Close button
    local closeButton = Instance.new("TextButton")
    closeButton.Name = "CloseButton"
    closeButton.Size = UDim2.new(0.06, 0, 0.8, 0)
    closeButton.Position = UDim2.new(0.93, 0, 0.1, 0)
    closeButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    closeButton.BorderSizePixel = 0
    closeButton.Text = "X"
    closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeButton.TextScaled = true
    closeButton.Font = Enum.Font.GothamBold
    closeButton.Parent = titleBar

    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(0, 6)
    closeCorner.Parent = closeButton

    closeButton.MouseButton1Click:Connect(function()
        self:Hide()
    end)

    -- Create tab buttons
    local tabFrame = Instance.new("Frame")
    tabFrame.Name = "TabFrame"
    tabFrame.Size = UDim2.new(1, 0, 0.1, 0)
    tabFrame.Position = UDim2.new(0, 0, 0.12, 0)
    tabFrame.BackgroundTransparency = 1
    tabFrame.Parent = mainFrame

    local tilesTab = self:CreateTabButton(tabFrame, "Tiles", UDim2.new(0, 0, 0, 0), true)
    local equipmentTab = self:CreateTabButton(tabFrame, "Equipment", UDim2.new(0.5, 0, 0, 0), false)

    -- Create tile panel
    tilePanel = Instance.new("ScrollingFrame")
    tilePanel.Name = "TilePanel"
    tilePanel.Size = UDim2.new(0.96, 0, 0.73, 0)
    tilePanel.Position = UDim2.new(0.02, 0, 0.24, 0)
    tilePanel.BackgroundTransparency = 1
    tilePanel.ScrollBarThickness = 4
    tilePanel.ScrollBarImageColor3 = Color3.fromRGB(100, 100, 100)
    tilePanel.Parent = mainFrame

    local tileLayout = Instance.new("UIGridLayout")
    tileLayout.CellSize = UDim2.new(0.48, 0, 0.45, 0)
    tileLayout.CellPadding = UDim2.new(0.02, 0, 0.03, 0)
    tileLayout.Parent = tilePanel

    -- Create equipment panel
    equipmentPanel = Instance.new("ScrollingFrame")
    equipmentPanel.Name = "EquipmentPanel"
    equipmentPanel.Size = UDim2.new(0.96, 0, 0.73, 0)
    equipmentPanel.Position = UDim2.new(0.02, 0, 0.24, 0)
    equipmentPanel.BackgroundTransparency = 1
    equipmentPanel.ScrollBarThickness = 4
    equipmentPanel.ScrollBarImageColor3 = Color3.fromRGB(100, 100, 100)
    equipmentPanel.Visible = false
    equipmentPanel.Parent = mainFrame

    local equipLayout = Instance.new("UIGridLayout")
    equipLayout.CellSize = UDim2.new(0.31, 0, 0.9, 0)
    equipLayout.CellPadding = UDim2.new(0.02, 0, 0.03, 0)
    equipLayout.Parent = equipmentPanel

    -- Tab switching
    tilesTab.MouseButton1Click:Connect(function()
        tilePanel.Visible = true
        equipmentPanel.Visible = false
        tilesTab.BackgroundColor3 = Color3.fromRGB(0, 120, 200)
        equipmentTab.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    end)

    equipmentTab.MouseButton1Click:Connect(function()
        tilePanel.Visible = false
        equipmentPanel.Visible = true
        tilesTab.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
        equipmentTab.BackgroundColor3 = Color3.fromRGB(0, 120, 200)
    end)

    -- Populate panels
    self:PopulateTilePanel()
    self:PopulateEquipmentPanel()

    -- Setup keyboard toggle
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if input.KeyCode == Enum.KeyCode.B then
            self:Toggle()
        end
    end)

    -- Hide initially
    self:Hide()
end

function BuildMenuUI:CreateTabButton(parent, text, position, active)
    local tab = Instance.new("TextButton")
    tab.Name = text .. "Tab"
    tab.Size = UDim2.new(0.48, 0, 0.9, 0)
    tab.Position = position
    tab.BackgroundColor3 = active and Color3.fromRGB(0, 120, 200) or Color3.fromRGB(60, 60, 60)
    tab.BorderSizePixel = 0
    tab.Text = text
    tab.TextColor3 = Color3.fromRGB(255, 255, 255)
    tab.TextScaled = true
    tab.Font = Enum.Font.GothamBold
    tab.Parent = parent

    local tabCorner = Instance.new("UICorner")
    tabCorner.CornerRadius = UDim.new(0, 6)
    tabCorner.Parent = tab

    return tab
end

function BuildMenuUI:PopulateTilePanel()
    for tileType, info in pairs(TILE_INFO) do
        local card = self:CreateBuildCard(tilePanel, info.name, "$" .. info.cost, info.desc, info.color)

        card.MouseButton1Click:Connect(function()
            if playerController then
                playerController:StartTilePlacement(tileType)
                self:Hide()
            end
        end)
    end
end

function BuildMenuUI:PopulateEquipmentPanel()
    for equipType, info in pairs(EQUIPMENT_INFO) do
        local card = self:CreateBuildCard(equipmentPanel, info.name, "$" .. info.cost, info.desc, info.color)

        card.MouseButton1Click:Connect(function()
            -- For equipment, we need the player to click on an existing compatible tile
            -- For now, show a notification
            if playerController then
                -- Start equipment placement mode
                playerController:StartTilePlacement(equipType)
                self:Hide()
            end
        end)
    end
end

function BuildMenuUI:CreateBuildCard(parent, name, cost, description, color)
    local card = Instance.new("TextButton")
    card.Name = name
    card.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    card.BorderSizePixel = 0
    card.Text = ""
    card.AutoButtonColor = true
    card.Parent = parent

    local cardCorner = Instance.new("UICorner")
    cardCorner.CornerRadius = UDim.new(0, 8)
    cardCorner.Parent = card

    -- Color indicator strip
    local colorStrip = Instance.new("Frame")
    colorStrip.Size = UDim2.new(1, 0, 0.06, 0)
    colorStrip.Position = UDim2.new(0, 0, 0, 0)
    colorStrip.BackgroundColor3 = color
    colorStrip.BorderSizePixel = 0
    colorStrip.Parent = card

    -- Name label
    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(0.9, 0, 0.3, 0)
    nameLabel.Position = UDim2.new(0.05, 0, 0.1, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = name
    nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLabel.TextScaled = true
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextXAlignment = Enum.TextXAlignment.Left
    nameLabel.Parent = card

    -- Cost label
    local costLabel = Instance.new("TextLabel")
    costLabel.Size = UDim2.new(0.9, 0, 0.25, 0)
    costLabel.Position = UDim2.new(0.05, 0, 0.4, 0)
    costLabel.BackgroundTransparency = 1
    costLabel.Text = cost
    costLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
    costLabel.TextScaled = true
    costLabel.Font = Enum.Font.GothamSemibold
    costLabel.TextXAlignment = Enum.TextXAlignment.Left
    costLabel.Parent = card

    -- Description label
    local descLabel = Instance.new("TextLabel")
    descLabel.Size = UDim2.new(0.9, 0, 0.2, 0)
    descLabel.Position = UDim2.new(0.05, 0, 0.68, 0)
    descLabel.BackgroundTransparency = 1
    descLabel.Text = description
    descLabel.TextColor3 = Color3.fromRGB(170, 170, 170)
    descLabel.TextScaled = true
    descLabel.Font = Enum.Font.Gotham
    descLabel.TextXAlignment = Enum.TextXAlignment.Left
    descLabel.Parent = card

    -- Hover effect
    card.MouseEnter:Connect(function()
        TweenService:Create(card, TweenInfo.new(0.15), {
            BackgroundColor3 = Color3.fromRGB(70, 70, 70)
        }):Play()
    end)

    card.MouseLeave:Connect(function()
        TweenService:Create(card, TweenInfo.new(0.15), {
            BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        }):Play()
    end)

    return card
end

function BuildMenuUI:Show()
    isVisible = true
    screenGui.Enabled = true

    -- Animate in from bottom
    mainFrame.Position = UDim2.new(0.2, 0, 1, 0)
    TweenService:Create(mainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.new(0.2, 0, 0.62, 0)
    }):Play()
end

function BuildMenuUI:Hide()
    isVisible = false

    -- Animate out to bottom
    local tween = TweenService:Create(mainFrame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        Position = UDim2.new(0.2, 0, 1, 0)
    })
    tween:Play()

    tween.Completed:Connect(function()
        if not isVisible then
            screenGui.Enabled = false
        end
    end)
end

function BuildMenuUI:Toggle()
    if isVisible then
        self:Hide()
    else
        self:Show()
    end
end

function BuildMenuUI:IsVisible()
    return isVisible
end

return BuildMenuUI
