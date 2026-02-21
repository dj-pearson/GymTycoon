local CoreRegistry = {}
local systems = {}

function CoreRegistry:Register(systemName, systemModule)
    if systems[systemName] then
        warn("System", systemName, "is already registered!")
        return false
    end

    -- If the module has a .new() constructor, instantiate it
    -- Otherwise store the module table directly (e.g., DataManager uses static methods)
    local instance
    if systemModule.new then
        instance = systemModule.new()
    else
        instance = systemModule
    end

    systems[systemName] = instance
    return true
end

function CoreRegistry:GetSystem(systemName)
    if not systems[systemName] then
        warn("System", systemName, "is not registered!")
        return nil
    end

    return systems[systemName]
end

function CoreRegistry:Initialize()
    -- Initialize all registered systems in the correct order
    local initOrder = {
        "DataManager",
        "TileSystem",
        "EquipmentSystem",
        "MembershipSystem",
        "ChallengeSystem",
        "ProgressionSystem",
        "StaffSystem",
        "RevenueSystem"
    }

    for _, systemName in ipairs(initOrder) do
        local system = systems[systemName]
        if system and system.Initialize then
            local success, err = pcall(function()
                system:Initialize()
            end)
            if success then
                print("[CoreRegistry] Initialized:", systemName)
            else
                warn("[CoreRegistry] Failed to initialize", systemName, ":", err)
            end
        end
    end
end

return CoreRegistry
