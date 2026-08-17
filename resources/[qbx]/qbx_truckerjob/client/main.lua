local sharedConfig = require 'config.shared'

local isUIOpen = false
local currentStage = nil
local currentContract = nil
local loadedCount = 0
local targetStoreIndex = nil

local forkliftVeh = nil
local trailerVeh = nil
local truckVeh = nil
local palletProps = {}
local activeBlips = {}

local truckerPed = nil
local receiverPed = nil

-- ── Helpers ───────────────────────────────────────

local function clearBlips()
    for k, blip in pairs(activeBlips) do
        if DoesBlipExist(blip) then RemoveBlip(blip) end
        activeBlips[k] = nil
    end
end

local function addBlip(key, entity, sprite, color, scale, label, route)
    local blip
    if type(entity) == 'vector3' then
        blip = AddBlipForCoord(entity.x, entity.y, entity.z)
    else
        blip = AddBlipForEntity(entity)
    end
    SetBlipSprite(blip, sprite)
    SetBlipColour(blip, color)
    SetBlipScale(blip, scale)
    if route then SetBlipRoute(blip, true) end
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentSubstringPlayerName(label)
    EndTextCommandSetBlipName(blip)
    activeBlips[key] = blip
    return blip
end

local function closeUI()
    if isUIOpen then
        SetNuiFocus(false, false)
        isUIOpen = false
        SendNUIMessage({ action = 'closeUI' })
    end
end

-- ── NUI ──────────────────────────────────────────

local function openDashboard()
    if isUIOpen then return end

    -- Get player data from server (must run in coroutine; ox_target wraps onSelect in coroutine)
    local data = lib.callback.await('qbx_truckerjob:server:getTruckerData', false)
    if not data then
        exports.qbx_core:Notify('Fehler beim Laden der Daten.', 'error')
        return
    end

    isUIOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({
        action    = 'openUI',
        playerData = data,
        contracts  = sharedConfig.locations.contracts,
        vehicles   = sharedConfig.locations.vehicles
    })
end

RegisterNUICallback('closeUI', function(_, cb)
    closeUI()
    cb('ok')
end)

RegisterNUICallback('finishDeliverySignature', function(_, cb)
    closeUI()
    cb('ok')

    if currentStage ~= 'delivering' then return end
    currentStage = 'returning'

    local health = DoesEntityExist(trailerVeh) and GetEntityHealth(trailerVeh) or 1000
    local dmgPct = math.max(0, math.floor((1000 - math.min(1000, health)) / 10))

    TriggerServerEvent('qbx_truckerjob:server:finishDelivery', currentContract.id, targetStoreIndex, dmgPct)

    -- Delete trailer
    if DoesEntityExist(trailerVeh) then DeleteVehicle(trailerVeh); trailerVeh = nil end

    -- Delete receiver NPC
    if DoesEntityExist(receiverPed) then
        exports.ox_target:removeLocalEntity(receiverPed)
        DeleteEntity(receiverPed)
        receiverPed = nil
    end

    clearBlips()
    exports.qbx_core:Notify('Lieferung unterschrieben! Bringe den Lkw zurück zum Depot.', 'success')
    addBlip('return', sharedConfig.locations.vehicle.coords, 478, 3, 0.8, 'Rückgabeort', true)
end)

RegisterNUICallback('startJob', function(data, cb)
    closeUI()

    local contractId = data.contractId
    selectedTruckModel = data.vehicleModel

    currentContract = nil
    for _, c in ipairs(sharedConfig.locations.contracts) do
        if c.id == contractId then currentContract = c break end
    end

    if not currentContract then
        exports.qbx_core:Notify('Ungültiger Vertrag.', 'error')
        cb('ok')
        return
    end

    loadedCount = 0
    currentStage = 'loading'
    exports.qbx_core:Notify('Vertrag gestartet! Belade den Trailer mit dem Gabelstapler.', 'info')

    -- Get pallet spawn coords from server (we can just read them from sharedConfig)
    local forkCoords = sharedConfig.locations.forklift.coords
    local trailerCoords = sharedConfig.locations.trailer.coords
    local palletSpawns = sharedConfig.locations.forklift.palletSpawns

    -- Spawn Forklift Client-Side
    local forkModel = joaat('forklift')
    lib.requestModel(forkModel)
    forkliftVeh = CreateVehicle(forkModel, forkCoords.x, forkCoords.y, forkCoords.z, forkCoords.w, true, false)
    SetModelAsNoLongerNeeded(forkModel)

    local t1 = 100
    while not DoesEntityExist(forkliftVeh) and t1 > 0 do Wait(10); t1 = t1 - 1 end
    if DoesEntityExist(forkliftVeh) then
        local plate = GetVehicleNumberPlateText(forkliftVeh)
        local modelName = GetDisplayNameFromVehicleModel(forkModel)
        exports['qs-vehiclekeys']:GiveKeys(plate, modelName, true)
        SetVehicleEngineOn(forkliftVeh, true, true, false)
    else
        exports.qbx_core:Notify('Gabelstapler konnte nicht gespawnt werden.', 'error')
    end

    -- Spawn Trailer Client-Side
    local trailerModelHash = joaat(currentContract.trailerModel)
    lib.requestModel(trailerModelHash)
    trailerVeh = CreateVehicle(trailerModelHash, trailerCoords.x, trailerCoords.y, trailerCoords.z, trailerCoords.w, true, false)
    SetModelAsNoLongerNeeded(trailerModelHash)

    local t2 = 100
    while not DoesEntityExist(trailerVeh) and t2 > 0 do Wait(10); t2 = t2 - 1 end
    if DoesEntityExist(trailerVeh) then
        addBlip('trailer', trailerVeh, 479, 3, 0.8, 'Trailer', false)
    else
        exports.qbx_core:Notify('Trailer konnte nicht gespawnt werden.', 'error')
    end

    -- Spawn pallets client-side
    palletProps = {}
    local palletModel = joaat('prop_pallet_01a')
    lib.requestModel(palletModel)

    for i, spawnCoord in ipairs(palletSpawns) do
        local obj = CreateObject(palletModel, spawnCoord.x, spawnCoord.y, spawnCoord.z, true, true, false)
        local t = 100
        while not DoesEntityExist(obj) and t > 0 do Wait(10); t = t - 1 end
        if DoesEntityExist(obj) then
            SetEntityHeading(obj, spawnCoord.w)
            -- Pallets are no longer frozen by default
            palletProps[#palletProps + 1] = obj
            addBlip('pallet_' .. i, obj, 478, 5, 0.7, 'Frachtpalette', false)
        end
    end
    SetModelAsNoLongerNeeded(palletModel)

    -- Loading detection thread
    CreateThread(function()
        while currentStage == 'loading' do
            Wait(400)
            if not DoesEntityExist(trailerVeh) then break end
            local backCoords = GetOffsetFromEntityInWorldCoords(trailerVeh, 0.0, -6.5, 0.0)

            for i = #palletProps, 1, -1 do
                local prop = palletProps[i]
                if not DoesEntityExist(prop) then
                    table.remove(palletProps, i)
                else
                    if #(backCoords - GetEntityCoords(prop)) < 3.5 then
                        DeleteObject(prop)
                        table.remove(palletProps, i)
                        loadedCount = loadedCount + 1

                        local bkey = 'pallet_' .. i
                        if activeBlips[bkey] then RemoveBlip(activeBlips[bkey]); activeBlips[bkey] = nil end
                        exports.qbx_core:Notify(('Palette verladen (%s/3)'):format(loadedCount), 'success')

                        if loadedCount >= 3 then
                            currentStage = 'renting'
                            if DoesEntityExist(forkliftVeh) then DeleteVehicle(forkliftVeh); forkliftVeh = nil end
                            clearBlips()
                            exports.qbx_core:Notify('Alle Paletten verladen! Hole nun den Lkw und koppele den Trailer an.', 'success')
                            -- Reshow trailer blip for coupling
                            if DoesEntityExist(trailerVeh) then
                                addBlip('trailer', trailerVeh, 479, 3, 0.8, 'Trailer koppeln', true)
                            end
                        end
                    end
                end
            end
        end
    end)

    cb('ok')
end)

-- Truck spawn triggered by server after bail payment
RegisterNetEvent('qbx_truckerjob:client:spawnVehicle', function(model)
    local spawnCoords = sharedConfig.locations.vehicle.coords

    local vehModel = joaat(model)
    lib.requestModel(vehModel)
    truckVeh = CreateVehicle(vehModel, spawnCoords.x, spawnCoords.y, spawnCoords.z, sharedConfig.locations.vehicle.rotation, true, false)
    SetModelAsNoLongerNeeded(vehModel)

    local t = 100
    while not DoesEntityExist(truckVeh) and t > 0 do Wait(10); t = t - 1 end
    if not DoesEntityExist(truckVeh) then return end

    local plate = GetVehicleNumberPlateText(truckVeh)
    exports['qs-vehiclekeys']:GiveKeys(plate, GetDisplayNameFromVehicleModel(joaat(model)), true)
    TaskWarpPedIntoVehicle(cache.ped, truckVeh, -1)
    SetVehicleEngineOn(truckVeh, true, true, false)

    currentStage = 'attaching'
    exports.qbx_core:Notify('Koppele den Trailer an deinen Lkw.', 'info')

    -- Monitor coupling
    CreateThread(function()
        while currentStage == 'attaching' do
            Wait(1000)
            if IsVehicleAttachedToTrailer(truckVeh) then
                currentStage = 'delivering'
                clearBlips()

                targetStoreIndex = math.random(1, #sharedConfig.locations.stores)
                local store = sharedConfig.locations.stores[targetStoreIndex]
                exports.qbx_core:Notify(('Liefere die Fracht zu: %s'):format(store.label), 'success')
                addBlip('store', store.coords, 478, 5, 0.9, 'Lieferort', true)

                -- Spawn Receiver NPC
                local pedHash = joaat('s_m_m_linecook')
                lib.requestModel(pedHash)
                local storePed = CreatePed(4, pedHash, store.coords.x, store.coords.y, store.coords.z - 1.0, store.rotation, false, true)
                SetEntityAsMissionEntity(storePed, true, true)
                SetBlockingOfNonTemporaryEvents(storePed, true)
                FreezeEntityPosition(storePed, true)
                SetEntityInvincible(storePed, true)
                SetModelAsNoLongerNeeded(pedHash)
                receiverPed = storePed

                exports.ox_target:addLocalEntity(storePed, {
                    {
                        name = 'trucker_delivery_sign',
                        icon = 'fa-solid fa-file-signature',
                        label = 'Lieferschein unterschreiben',
                        canInteract = function()
                            return currentStage == 'delivering'
                        end,
                        onSelect = function()
                            if DoesEntityExist(trailerVeh) then
                                local tCoords = GetEntityCoords(trailerVeh)
                                if #(store.coords - tCoords) < 30.0 then
                                    -- Calculate payout estimate
                                    local depotCoords = sharedConfig.locations.main.coords
                                    local distance = math.floor(#(depotCoords - store.coords))
                                    local estimatedPay = math.floor(distance * 1.5 * currentContract.multiplier)
                                    -- Open Signature UI with delivery info
                                    SetNuiFocus(true, true)
                                    isUIOpen = true
                                    SendNUIMessage({
                                        action        = 'openSignature',
                                        contractTitle = currentContract.title,
                                        cargoType     = currentContract.cargoType,
                                        storeLabel    = store.label,
                                        distance      = distance,
                                        estimatedPay  = estimatedPay,
                                        xpReward      = currentContract.xpReward,
                                    })
                                else
                                    exports.qbx_core:Notify('Fahre mit dem Trailer näher an den Lieferort (max. 30m)!', 'error')
                                end
                            else
                                exports.qbx_core:Notify('Kein Trailer gefunden!', 'error')
                            end
                        end
                    }
                })
            end
        end
    end)
end)

-- ── Startup: NPC + Targets ────────────────────────

CreateThread(function()
    local mainLoc = sharedConfig.locations.main

    -- Depot blip
    local depotBlip = AddBlipForCoord(mainLoc.coords.x, mainLoc.coords.y, mainLoc.coords.z)
    SetBlipSprite(depotBlip, 477)
    SetBlipColour(depotBlip, 3)
    SetBlipScale(depotBlip, 0.8)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentSubstringPlayerName("Trucker Depot")
    EndTextCommandSetBlipName(depotBlip)

    -- Spawn NPC Spediteur
    local pedHash = joaat('s_m_m_trucker_01')
    RequestModel(pedHash)
    local modelTimeout = 100
    while not HasModelLoaded(pedHash) and modelTimeout > 0 do
        Wait(50)
        modelTimeout = modelTimeout - 1
    end

    if HasModelLoaded(pedHash) then
        truckerPed = CreatePed(4, pedHash, mainLoc.coords.x, mainLoc.coords.y, mainLoc.coords.z - 1.0, mainLoc.rotation, false, true)
        SetEntityAsMissionEntity(truckerPed, true, true)
        SetBlockingOfNonTemporaryEvents(truckerPed, true)
        FreezeEntityPosition(truckerPed, true)
        SetEntityInvincible(truckerPed, true)
        SetModelAsNoLongerNeeded(pedHash)

        exports.ox_target:addLocalEntity(truckerPed, {
            {
                name  = 'trucker_depot_ped',
                icon  = 'fa-solid fa-truck',
                label = 'Trucker-Dashboard öffnen',
                canInteract = function()
                    return currentStage == nil
                end,
                onSelect = function()
                    CreateThread(function()
                        openDashboard()
                    end)
                end
            },
            {
                name  = 'trucker_bail',
                icon  = 'fa-solid fa-key',
                label = 'Lkw-Kaution bezahlen',
                canInteract = function()
                    return currentStage == 'renting'
                end,
                onSelect = function()
                    if currentContract and selectedTruckModel then
                        TriggerServerEvent('qbx_truckerjob:server:doBail', selectedTruckModel)
                    end
                end
            },
            {
                name  = 'trucker_return',
                icon  = 'fa-solid fa-square-check',
                label = 'Miet-Lkw zurückgeben',
                canInteract = function()
                    return currentStage == 'returning'
                end,
                onSelect = function()
                    if truckVeh and DoesEntityExist(truckVeh) then
                        local plate     = GetVehicleNumberPlateText(truckVeh)
                        local modelName = GetDisplayNameFromVehicleModel(GetEntityModel(truckVeh))
                        exports['qs-vehiclekeys']:RemoveKeys(plate, modelName)
                        DeleteVehicle(truckVeh)
                        truckVeh = nil
                    end
                    TriggerServerEvent('qbx_truckerjob:server:returnVehicle')
                    clearBlips()
                    currentStage    = nil
                    currentContract = nil
                    selectedTruckModel = nil
                    exports.qbx_core:Notify('Kaution zurückerhalten! Job abgeschlossen.', 'success')
                end
            }
        })
    end

end)

-- ── Resource Stop Cleanup ─────────────────────────

AddEventHandler('onResourceStop', function(res)
    if GetCurrentResourceName() ~= res then return end
    if isUIOpen then
        SetNuiFocus(false, false)
        isUIOpen = false
    end

    if DoesEntityExist(forkliftVeh) then DeleteVehicle(forkliftVeh) end
    if DoesEntityExist(trailerVeh) then DeleteVehicle(trailerVeh) end
    if DoesEntityExist(truckVeh) then DeleteVehicle(truckVeh) end
    if DoesEntityExist(receiverPed) then DeleteEntity(receiverPed) end

    if palletProps then
        for _, prop in pairs(palletProps) do
            if DoesEntityExist(prop) then DeleteEntity(prop) end
        end
    end
end)

-- ── Debug Command ─────────────────────────────────
-- Test NUI directly: /testtruckerui
RegisterCommand('testtruckerui', function()
    SetNuiFocus(true, true)
    isUIOpen = true
    SendNUIMessage({
        action     = 'openUI',
        playerData = { name = 'Test Fahrer', level = 2, xp = 120, stats = { deliveries = 5 } },
        contracts  = sharedConfig.locations.contracts,
        vehicles   = sharedConfig.locations.vehicles
    })
end, false)

-- Admin: Skip loading (instantly mark all pallets as loaded)
-- Usage: /truckerskip
RegisterCommand('truckerskip', function()
    if currentStage ~= 'loading' then
        exports.qbx_core:Notify('Nur während des Beladens nutzbar!', 'error')
        return
    end

    -- Delete all remaining pallets
    for _, prop in pairs(palletProps) do
        if DoesEntityExist(prop) then DeleteObject(prop) end
    end
    palletProps = {}

    -- Clear pallet blips
    clearBlips()

    -- Skip to renting stage
    loadedCount = 3
    currentStage = 'renting'

    if DoesEntityExist(forkliftVeh) then DeleteVehicle(forkliftVeh); forkliftVeh = nil end

    -- Re-show trailer blip
    if DoesEntityExist(trailerVeh) then
        addBlip('trailer', trailerVeh, 479, 3, 0.8, 'Trailer koppeln', true)
    end

    exports.qbx_core:Notify('[ADMIN] Beladen übersprungen! Hole nun den Lkw.', 'success')
end, false)
