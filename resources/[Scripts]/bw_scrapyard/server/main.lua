lib.locale()
local config = require 'config.server'

local activeMissions = {}
local playerCooldowns = {}

lib.callback.register('bw_scrapyard:server:requestMission', function(source)
    local player = exports.qbx_core:GetPlayer(source)
    if not player then return false, locale('error.not_logged_in') end
    local cid = player.PlayerData.citizenid

    if activeMissions[cid] then
        return false, locale('error.already_active')
    end

    if playerCooldowns[cid] and os.time() < playerCooldowns[cid] then
        local remaining = math.ceil((playerCooldowns[cid] - os.time()) / 60)
        return false, locale('error.cooldown'):format(remaining)
    end

    local randVehicleModel = config.vehicles[math.random(1, #config.vehicles)]
    local randLocation = config.spawnLocations[math.random(1, #config.spawnLocations)]

    local veh = CreateVehicle(joaat(randVehicleModel), randLocation.x, randLocation.y, randLocation.z, randLocation.w, true, true)
    
    local timer = 0
    while not DoesEntityExist(veh) and timer < 50 do
        Wait(100)
        timer = timer + 1
    end

    if not DoesEntityExist(veh) then
        return false, locale('error.vehicle_not_found')
    end

    SetVehicleDoorsLocked(veh, 2)
    local netId = NetworkGetNetworkIdFromEntity(veh)
    
    -- Spawn tow truck
    local towSpawn = config.towTruckSpawn
    local towVeh = CreateVehicle(joaat(config.towTruckModel), towSpawn.x, towSpawn.y, towSpawn.z, towSpawn.w, true, true)
    
    local towTimer = 0
    while not DoesEntityExist(towVeh) and towTimer < 50 do
        Wait(100)
        towTimer = towTimer + 1
    end
    
    local towNetId = nil
    if DoesEntityExist(towVeh) then
        local towPlate = "SCRAP" .. math.random(100, 999)
        SetVehicleNumberPlateText(towVeh, towPlate)
        SetVehicleDoorsLocked(towVeh, 1)
        towNetId = NetworkGetNetworkIdFromEntity(towVeh)
        
        if GetResourceState('qs-vehiclekeys') == 'started' then
            exports['qs-vehiclekeys']:GiveKeys(source, towVeh)
        else
            TriggerClientEvent('qb-vehiclekeys:client:AddKeys', source, towPlate)
        end
    end
    
    activeMissions[cid] = {
        netId = netId,
        towNetId = towNetId,
        model = randVehicleModel,
        location = randLocation
    }

    return true, activeMissions[cid]
end)

lib.callback.register('bw_scrapyard:server:scrapVehicle', function(source, netId)
    local player = exports.qbx_core:GetPlayer(source)
    if not player then return false end
    local cid = player.PlayerData.citizenid

    if not activeMissions[cid] then return false end
    if activeMissions[cid].netId ~= netId then return false end

    local entity = NetworkGetEntityFromNetworkId(netId)
    if not DoesEntityExist(entity) then return false end

    local maxWheels = GetVehicleNumberOfWheels(entity)
    if maxWheels == 0 then maxWheels = 4 end -- fallback
    local tireCount = 0

    DeleteEntity(entity)

    local towNetId = activeMissions[cid].towNetId
    if towNetId then
        local towEntity = NetworkGetEntityFromNetworkId(towNetId)
        if DoesEntityExist(towEntity) then
            DeleteEntity(towEntity)
        end
    end

    -- Give mechanic parts rewards
    for _ = 1, math.random(1, 3) do
        local item = config.items[math.random(1, #config.items)]
        
        if item == 'car_tire' then
            tireCount = tireCount + 1
            if tireCount > maxWheels then
                -- Re-roll if we exceeded the wheels the vehicle actually has
                item = 'metalscrap'
            end
        end
        
        local condition = math.random(20, 80)
        local metadata = {
            description = locale('text.used_part'):format(condition),
            durability = condition
        }
        exports.ox_inventory:AddItem(source, item, 1, metadata)
        Wait(100)
    end
    
    -- Give some scrap
    exports.ox_inventory:AddItem(source, 'metalscrap', math.random(10, 20))

    activeMissions[cid] = nil
    playerCooldowns[cid] = os.time() + (config.Cooldown * 60)

    return true
end)

lib.callback.register('bw_scrapyard:server:cancelMission', function(source)
    local player = exports.qbx_core:GetPlayer(source)
    if not player then return false end
    local cid = player.PlayerData.citizenid
    
    if activeMissions[cid] then
        local netId = activeMissions[cid].netId
        local entity = NetworkGetEntityFromNetworkId(netId)
        if DoesEntityExist(entity) then
            DeleteEntity(entity)
        end
        local towNetId = activeMissions[cid].towNetId
        if towNetId then
            local towEntity = NetworkGetEntityFromNetworkId(towNetId)
            if DoesEntityExist(towEntity) then
                DeleteEntity(towEntity)
            end
        end
        activeMissions[cid] = nil
        return true
    end
    return false
end)
