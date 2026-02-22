local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Constants = require(ReplicatedStorage.shared.Constants)

local StaffSystem = {}
StaffSystem.__index = StaffSystem

-- Private variables
local staffData = {}
local activeStaff = {}

function StaffSystem.new()
    local self = setmetatable({}, StaffSystem)
    return self
end

function StaffSystem:Initialize()
    -- Create Staff folder in workspace if it doesn't exist
    if not workspace:FindFirstChild("Staff") then
        local folder = Instance.new("Folder")
        folder.Name = "Staff"
        folder.Parent = workspace
    end

    -- Start staff update loop (throttled to every 1 second instead of every frame)
    task.spawn(function()
        while true do
            task.wait(1)
            self:UpdateStaff(1)
        end
    end)

    print("StaffSystem initialized")
end

function StaffSystem:HireStaff(player, staffType)
    local staffTemplate = Constants.STAFF[staffType]
    if not staffTemplate then
        return nil, "Invalid staff type"
    end

    -- Create new staff instance
    local staffId = #staffData + 1
    local staff = {
        id = staffId,
        type = staffType,
        name = staffTemplate.name,
        specialization = staffTemplate.specialization,
        ownerId = player.UserId,
        hireDate = os.time(),
        energy = staffTemplate.maxEnergy,
        experience = 0,
        efficiency = staffTemplate.taskEfficiency,
        satisfaction = 1.0,
        currentTask = nil,
        taskProgress = 0
    }

    -- Store staff data
    staffData[staffId] = staff

    -- Create physical staff
    self:CreatePhysicalStaff(staff)

    return staff
end

function StaffSystem:CreatePhysicalStaff(staff)
    local staffFolder = workspace:FindFirstChild("Staff")
    if not staffFolder then
        staffFolder = Instance.new("Folder")
        staffFolder.Name = "Staff"
        staffFolder.Parent = workspace
    end

    -- Create staff model
    local staffModel = Instance.new("Model")
    staffModel.Name = "Staff_" .. staff.id

    -- Create staff character
    local character = Instance.new("Part")
    character.Name = "Character"
    character.Size = Vector3.new(1, 4, 1)
    character.Position = Vector3.new(0, 2, 0)
    character.Anchored = true
    character.CanCollide = true
    character.Parent = staffModel

    -- Set color based on specialization
    if staff.specialization == "MAINTENANCE" then
        character.Color = Color3.fromRGB(255, 165, 0) -- Orange
    elseif staff.specialization == "CLEANING" then
        character.Color = Color3.fromRGB(0, 191, 255) -- Light blue
    elseif staff.specialization == "TRAINING" then
        character.Color = Color3.fromRGB(50, 205, 50) -- Green
    end

    -- Create staff head
    local head = Instance.new("Part")
    head.Name = "Head"
    head.Size = Vector3.new(1, 1, 1)
    head.Shape = Enum.PartType.Ball
    head.Position = Vector3.new(0, 4.5, 0)
    head.Anchored = true
    head.CanCollide = true
    head.Color = character.Color
    head.Parent = staffModel

    -- Create staff status indicator
    local statusGui = Instance.new("BillboardGui")
    statusGui.Name = "StatusGui"
    statusGui.Size = UDim2.new(0, 100, 0, 20)
    statusGui.StudsOffset = Vector3.new(0, 3, 0)
    statusGui.Parent = head

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Name = "NameLabel"
    nameLabel.Size = UDim2.new(1, 0, 0.5, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = staff.name
    nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLabel.TextScaled = true
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.Parent = statusGui

    local statusBar = Instance.new("Frame")
    statusBar.Name = "StatusBar"
    statusBar.Size = UDim2.new(1, 0, 0.4, 0)
    statusBar.Position = UDim2.new(0, 0, 0.6, 0)
    statusBar.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
    statusBar.Parent = statusGui

    -- Set primary part
    staffModel.PrimaryPart = character

    -- Store staff model
    activeStaff[staff.id] = staffModel
    staffModel.Parent = staffFolder
end

function StaffSystem:UpdateStaff(deltaTime)
    for staffId, staff in pairs(staffData) do
        local staffTemplate = Constants.STAFF[staff.type]
        if not staffTemplate then continue end

        -- Update energy
        staff.energy = math.min(
            staffTemplate.maxEnergy,
            staff.energy + staffTemplate.energyRegenRate * deltaTime
        )

        -- Update current task
        if staff.currentTask then
            staff.taskProgress = staff.taskProgress + deltaTime

            if staff.taskProgress >= staff.currentTask.duration then
                self:CompleteTask(staff)
            end
        else
            self:AssignTask(staff)
        end

        -- Update staff visuals
        self:UpdateStaffVisuals(staff)
    end
end

function StaffSystem:AssignTask(staff)
    if staff.energy < 20 then return end

    local equipmentSystem = self:GetSystem("EquipmentSystem")
    if not equipmentSystem then return end

    local newTask = nil

    if staff.specialization == "MAINTENANCE" then
        -- Find equipment needing maintenance via EquipmentSystem data
        local allEquipment = equipmentSystem:GetAllEquipment()
        for _, equipment in pairs(allEquipment) do
            if equipment.attributes.durability < 70 then
                newTask = {
                    type = "MAINTENANCE",
                    equipmentId = equipment.id,
                    duration = 30,
                    energyCost = 20
                }
                break
            end
        end
    elseif staff.specialization == "CLEANING" then
        local allEquipment = equipmentSystem:GetAllEquipment()
        for _, equipment in pairs(allEquipment) do
            if equipment.attributes.cleanliness < 70 then
                newTask = {
                    type = "CLEANING",
                    equipmentId = equipment.id,
                    duration = 20,
                    energyCost = 15
                }
                break
            end
        end
    elseif staff.specialization == "TRAINING" then
        local membershipSystem = self:GetSystem("MembershipSystem")
        if membershipSystem then
            -- Find members for any active player
            for _, player in pairs(game.Players:GetPlayers()) do
                local memberIds = membershipSystem:GetActiveMembers(player.UserId)
                for _, memberId in ipairs(memberIds) do
                    local member = membershipSystem:GetMemberData(memberId)
                    if member and member.satisfaction < 0.8 and not member.currentActivity then
                        newTask = {
                            type = "TRAINING",
                            memberId = member.id,
                            duration = Constants.STAFF.TRAINER.trainingDuration,
                            energyCost = Constants.STAFF.TRAINER.energyCost
                        }
                        break
                    end
                end
                if newTask then break end
            end
        end
    end

    if newTask then
        staff.currentTask = newTask
        staff.taskProgress = 0
        staff.energy = staff.energy - newTask.energyCost
    end
end

function StaffSystem:CompleteTask(staff)
    if not staff.currentTask then return end

    local currentTask = staff.currentTask

    if currentTask.type == "MAINTENANCE" then
        local equipmentSystem = self:GetSystem("EquipmentSystem")
        if equipmentSystem then
            equipmentSystem:MaintainEquipment(currentTask.equipmentId)
        end
    elseif currentTask.type == "CLEANING" then
        local equipmentSystem = self:GetSystem("EquipmentSystem")
        if equipmentSystem then
            equipmentSystem:CleanEquipment(currentTask.equipmentId)
        end
    elseif currentTask.type == "TRAINING" then
        local membershipSystem = self:GetSystem("MembershipSystem")
        if membershipSystem then
            local member = membershipSystem:GetMemberData(currentTask.memberId)
            if member then
                local staffTemplate = Constants.STAFF[staff.type]
                member.satisfaction = math.min(1.0, member.satisfaction + (staffTemplate.memberSatisfactionBoost or 0.2))
                member.loyalty = math.min(1.0, member.loyalty + 0.1)
            end
        end
    end

    -- Update staff experience
    local staffTemplate = Constants.STAFF[staff.type]
    staff.experience = staff.experience + staffTemplate.experienceGain
    staff.efficiency = staffTemplate.taskEfficiency * (1 + staff.experience * 0.1)

    -- Clear task
    staff.currentTask = nil
    staff.taskProgress = 0
end

function StaffSystem:UpdateStaffVisuals(staff)
    local staffModel = activeStaff[staff.id]
    if not staffModel then return end

    local head = staffModel:FindFirstChild("Head")
    if not head then return end

    local statusGui = head:FindFirstChild("StatusGui")
    if not statusGui then return end

    local statusBar = statusGui:FindFirstChild("StatusBar")
    if not statusBar then return end

    local energyPercent = staff.energy / Constants.STAFF[staff.type].maxEnergy
    statusBar.Size = UDim2.new(energyPercent, 0, 0.4, 0)

    if energyPercent > 0.7 then
        statusBar.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
    elseif energyPercent > 0.3 then
        statusBar.BackgroundColor3 = Color3.fromRGB(255, 255, 0)
    else
        statusBar.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
    end
end

function StaffSystem:FireStaff(staffId)
    local staff = staffData[staffId]
    if not staff then return false, "Staff not found" end

    local staffModel = activeStaff[staffId]
    if staffModel then
        staffModel:Destroy()
        activeStaff[staffId] = nil
    end

    staffData[staffId] = nil
    return true
end

function StaffSystem:GetStaffData(staffId)
    return staffData[staffId]
end

function StaffSystem:GetAllStaff()
    return staffData
end

function StaffSystem:GetActiveStaff()
    return activeStaff
end

function StaffSystem:GetSystem(systemName)
    local coreRegistry = require(script.Parent.CoreRegistry)
    return coreRegistry:GetSystem(systemName)
end

return StaffSystem
