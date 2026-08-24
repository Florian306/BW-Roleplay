local config = require 'config.server'

local activeMissions = {}
local playerCooldowns = {}

lib.callback.register('bw_scrapyard:server:requestMission', function(source)
    local player = exports.qbx_core:GetPlayer(source)
    if not player then return false, "Nicht eingeloggt" end
    local cid = player.PlayerData.citizenid

    if activeMissions[cid] then
        return false, "Du hast bereits einen aktiven Auftrag!"
    end

    if playerCooldowns[cid] and os.time() < playerCooldowns[cid] then
        local remaining = math.ceil((playerCooldowns[cid] - os.time()) / 60)
        return false, "Du musst noch " .. remaining .. " Minuten warten!"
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
        return false, "Fahrzeug konnte nicht gefunden werden."
    end

    SetVehicleDoorsLocked(veh, 2)
    local netId = NetworkGetNetworkIdFromEntity(veh)
    
    activeMissions[cid] = {
        netId = netId,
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

    DeleteEntity(entity)

    -- Give mechanic parts rewards
    for _ = 1, math.random(1, 3) do
        local item = config.items[math.random(1, #config.items)]
        local condition = math.random(20, 80)
        local metadata = {
            description = ('Gebrauchtes Ersatzteil vom Schrottplatz (%d%% Zustand)'):format(condition),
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
        activeMissions[cid] = nil
        return true
    end
    return false
end)
