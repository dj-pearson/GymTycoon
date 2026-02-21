local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Constants = require(ReplicatedStorage.shared.Constants)

local RevenueSystem = {}
RevenueSystem.__index = RevenueSystem

function RevenueSystem.new()
    local self = setmetatable({}, RevenueSystem)
    return self
end

function RevenueSystem:Initialize()
    -- Start revenue collection loop
    task.spawn(function()
        while true do
            task.wait(Constants.REVENUE.COLLECTION_INTERVAL)
            self:CollectRevenue()
        end
    end)

    -- Start salary payment loop (every 5 minutes = 1 game day)
    task.spawn(function()
        while true do
            task.wait(300)
            self:PayStaffSalaries()
        end
    end)

    print("RevenueSystem initialized")
end

function RevenueSystem:CollectRevenue()
    local dataManager = self:GetSystem("DataManager")
    local membershipSystem = self:GetSystem("MembershipSystem")

    if not dataManager or not membershipSystem then return end

    for _, player in pairs(Players:GetPlayers()) do
        local playerData = dataManager:GetPlayerData(player)
        if not playerData then continue end

        local totalRevenue = 0
        local memberIds = membershipSystem:GetActiveMembers(player.UserId)

        for _, memberId in ipairs(memberIds) do
            local member = membershipSystem:GetMemberData(memberId)
            if not member then continue end

            local membershipConfig = Constants.MEMBERSHIP[member.membershipType]
            if not membershipConfig then continue end

            -- Base fee
            local fee = membershipConfig.monthlyFee

            -- Satisfaction bonus: high satisfaction = more revenue
            local satisfactionBonus = 1 + (member.satisfaction * Constants.REVENUE.SATISFACTION_BONUS)
            fee = fee * satisfactionBonus

            -- Loyalty bonus: loyal members pay more consistently
            local loyaltyBonus = 1 + (member.loyalty * Constants.REVENUE.LOYALTY_BONUS)
            fee = fee * loyaltyBonus

            totalRevenue = totalRevenue + math.floor(fee)
        end

        if totalRevenue > 0 then
            dataManager:IncrementValue(player, "money", totalRevenue)

            -- Notify client of money update
            local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if remotes then
                local updateMoney = remotes:FindFirstChild("UpdateMoney")
                if updateMoney then
                    updateMoney:FireClient(player, playerData.money)
                end
            end

            -- Update challenge progress for money earned
            local challengeSystem = self:GetSystem("ChallengeSystem")
            if challengeSystem then
                challengeSystem:UpdateChallengeProgress(player, "money_earned", totalRevenue)
            end
        end
    end
end

function RevenueSystem:PayStaffSalaries()
    local dataManager = self:GetSystem("DataManager")
    local staffSystem = self:GetSystem("StaffSystem")

    if not dataManager or not staffSystem then return end

    local allStaff = staffSystem:GetAllStaff()

    -- Group staff by owner
    local staffByOwner = {}
    for _, staff in pairs(allStaff) do
        if staff.ownerId then
            staffByOwner[staff.ownerId] = staffByOwner[staff.ownerId] or {}
            table.insert(staffByOwner[staff.ownerId], staff)
        end
    end

    for userId, staffList in pairs(staffByOwner) do
        local player = Players:GetPlayerByUserId(userId)
        if not player then continue end

        local playerData = dataManager:GetPlayerData(player)
        if not playerData then continue end

        local totalSalary = 0
        for _, staff in ipairs(staffList) do
            local staffConfig = Constants.STAFF[staff.type]
            if staffConfig then
                totalSalary = totalSalary + staffConfig.salary
            end
        end

        if totalSalary > 0 then
            dataManager:IncrementValue(player, "money", -totalSalary)

            local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
            if remotes then
                local updateMoney = remotes:FindFirstChild("UpdateMoney")
                if updateMoney then
                    updateMoney:FireClient(player, playerData.money)
                end
            end
        end
    end
end

function RevenueSystem:GetPlayerRevenueSummary(player)
    local membershipSystem = self:GetSystem("MembershipSystem")
    local staffSystem = self:GetSystem("StaffSystem")

    if not membershipSystem or not staffSystem then
        return { income = 0, expenses = 0, net = 0 }
    end

    local income = 0
    local memberIds = membershipSystem:GetActiveMembers(player.UserId)

    for _, memberId in ipairs(memberIds) do
        local member = membershipSystem:GetMemberData(memberId)
        if member then
            local membershipConfig = Constants.MEMBERSHIP[member.membershipType]
            if membershipConfig then
                income = income + membershipConfig.monthlyFee
            end
        end
    end

    local expenses = 0
    local allStaff = staffSystem:GetAllStaff()
    for _, staff in pairs(allStaff) do
        if staff.ownerId == player.UserId then
            local staffConfig = Constants.STAFF[staff.type]
            if staffConfig then
                expenses = expenses + staffConfig.salary
            end
        end
    end

    return {
        income = income,
        expenses = expenses,
        net = income - expenses
    }
end

function RevenueSystem:GetSystem(systemName)
    local coreRegistry = require(script.Parent.CoreRegistry)
    return coreRegistry:GetSystem(systemName)
end

return RevenueSystem
