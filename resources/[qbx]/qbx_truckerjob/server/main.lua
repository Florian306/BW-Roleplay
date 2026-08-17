local sharedConfig = require 'config.shared'

local activeBails = {}

local function getPlayer(source)
    return exports.qbx_core:GetPlayer(source)
end

-- Helper: Spawn vehicle server-side using native CreateVehicle
local function spawnVehicle(model, coords, heading)
    local hash = type(model) == 'string' and joaat(model) or model
    local veh = CreateVehicle(hash, coords.x, coords.y, coords.z, heading, true, false)
    local timeout = 200
    while not DoesEntityExist(veh) and timeout > 0 do
        Wait(10)
        timeout = timeout - 1
    end
    if not DoesEntityExist(veh) then return nil end
    return veh
end

-- Get player data for NUI
lib.callback.register('qbx_truckerjob:server:getTruckerData', function(source)
    local player = getPlayer(source)
    if not player then return nil end

    local charInfo = player.PlayerData.charinfo
    local name = (charInfo.firstname or 'Fahrer') .. ' ' .. (charInfo.lastname or '')

    local level     = player.PlayerData.metadata['trucker_level'] or 1
    local xp        = player.PlayerData.metadata['trucker_xp'] or 0
    local deliveries = player.PlayerData.metadata['trucker_deliveries'] or 0

    return {
        name      = name,
        level     = level,
        xp        = xp,
        stats     = { deliveries = deliveries }
    }
end)

-- Spawn Forklift and Trailer server-side; pallets are spawned client-side
lib.callback.register('qbx_truckerjob:server:spawnForkliftAndPallets', function(source, contractId)
    local player = getPlayer(source)
    if not player then return nil end

    local contract = nil
    for _, c in ipairs(sharedConfig.locations.contracts) do
        if c.id == contractId then
            contract = c
            break
        end
    end
    if not contract then return nil end

    local forkCoords = sharedConfig.locations.forklift.coords
    local trailerCoords = sharedConfig.locations.trailer.coords

    -- Spawn Forklift
    local forklift = spawnVehicle('forklift', forkCoords, forkCoords.w)
    local forkliftNetId = forklift and NetworkGetNetworkIdFromEntity(forklift) or nil

    -- Spawn Trailer
    local trailer = spawnVehicle(contract.trailerModel, trailerCoords, trailerCoords.w)
    local trailerNetId = trailer and NetworkGetNetworkIdFromEntity(trailer) or nil

    return {
        forkliftNetId = forkliftNetId,
        trailerNetId  = trailerNetId,
        palletSpawns  = sharedConfig.locations.forklift.palletSpawns -- send coords to client
    }
end)

-- Delete forklift on loading complete
RegisterNetEvent('qbx_truckerjob:server:loadingDone', function()
    local src = source
    -- The client takes care of its own pallet objects (created client-side)
    -- Notify server to just wait for truck bail
end)

-- Bail handler for renting the truck
RegisterNetEvent('qbx_truckerjob:server:doBail', function(model)
    local src = source
    local player = getPlayer(src)
    if not player then return end

    local vehicleData = nil
    for _, v in ipairs(sharedConfig.locations.vehicles) do
        if v.model == model then vehicleData = v break end
    end
    if not vehicleData then return end

    local citizenid = player.PlayerData.citizenid
    local cash = player.PlayerData.money.cash or 0
    local bank = player.PlayerData.money.bank or 0

    if cash >= vehicleData.price then
        player.Functions.RemoveMoney('cash', vehicleData.price, 'trucker-bail')
    elseif bank >= vehicleData.price then
        player.Functions.RemoveMoney('bank', vehicleData.price, 'trucker-bail')
    else
        exports.qbx_core:Notify(src, 'Du hast nicht genug Geld für die Kaution!', 'error')
        return
    end

    activeBails[citizenid] = vehicleData.price
    TriggerClientEvent('qbx_truckerjob:client:spawnVehicle', src, model)
end)

-- Return vehicle / bail refund
RegisterNetEvent('qbx_truckerjob:server:returnVehicle', function()
    local src = source
    local player = getPlayer(src)
    if not player then return end

    local citizenid = player.PlayerData.citizenid
    if activeBails[citizenid] then
        player.Functions.AddMoney('cash', activeBails[citizenid], 'trucker-bail-refund')
        activeBails[citizenid] = nil
        exports.qbx_core:Notify(src, 'Kaution zurückerhalten!', 'success')
    end
end)

-- Payout and XP when delivery is complete
RegisterNetEvent('qbx_truckerjob:server:finishDelivery', function(contractId, storeIndex, damagePercentage)
    local src = source
    local player = getPlayer(src)
    if not player then return end

    local contract = nil
    for _, c in ipairs(sharedConfig.locations.contracts) do
        if c.id == contractId then contract = c break end
    end
    if not contract then return end

    local store = sharedConfig.locations.stores[storeIndex]
    if not store then return end

    local depotCoords = sharedConfig.locations.main.coords
    local storeCoords = store.coords
    local distance = #(depotCoords - storeCoords)

    local payout = math.floor(distance * 1.5 * contract.multiplier)

    if contract.cargoType == 'fragile' then
        local penalty = math.floor(payout * (damagePercentage / 100) * 0.5)
        payout = payout - penalty
    elseif contract.cargoType == 'hazmat' and damagePercentage > 20 then
        exports.qbx_core:Notify(src, 'Gefahrgut beschädigt! Lieferung gescheitert.', 'error')
        return
    end

    player.Functions.AddMoney('bank', payout, 'trucker-salary')
    exports.qbx_core:Notify(src, ('Lieferung abgeschlossen! +$%s'):format(payout), 'success')

    local level      = player.PlayerData.metadata['trucker_level'] or 1
    local xp         = player.PlayerData.metadata['trucker_xp'] or 0
    local deliveries = player.PlayerData.metadata['trucker_deliveries'] or 0

    xp = xp + contract.xpReward
    deliveries = deliveries + 1

    local xpNeeded = level * 500
    if xp >= xpNeeded then
        xp = xp - xpNeeded
        level = level + 1
        exports.qbx_core:Notify(src, ('Level UP! Du bist jetzt Level %s!'):format(level), 'success')
    else
        exports.qbx_core:Notify(src, ('+%s XP'):format(contract.xpReward), 'info')
    end

    player.Functions.SetMetaData('trucker_level', level)
    player.Functions.SetMetaData('trucker_xp', xp)
    player.Functions.SetMetaData('trucker_deliveries', deliveries)
end)
