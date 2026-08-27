lib.locale()
local config = require 'config.client'
local isBusy = false
local currentMission = nil
local missionBlip = nil
local towBlip = nil

local function cleanupMission()
    if missionBlip then
        RemoveBlip(missionBlip)
        missionBlip = nil
    end
    if towBlip then
        RemoveBlip(towBlip)
        towBlip = nil
    end
    currentMission = nil
end

local function setLocationsBlip()
    if not config.useBlips then return end
    local value = config.locations.main
    local blip = AddBlipForCoord(value.coords.x, value.coords.y, value.coords.z)
    SetBlipSprite(blip, value.blipIcon)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, 0.8)
    SetBlipAsShortRange(blip, true)
    SetBlipColour(blip, 9)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(value.blipName)
    EndTextCommandSetBlipName(blip)

    local deliverValue = config.locations.deliver
    local deliverBlip = AddBlipForCoord(deliverValue.coords.x, deliverValue.coords.y, deliverValue.coords.z)
    SetBlipSprite(deliverBlip, deliverValue.blipIcon)
    SetBlipDisplay(deliverBlip, 4)
    SetBlipScale(deliverBlip, 0.8)
    SetBlipAsShortRange(deliverBlip, true)
    SetBlipColour(deliverBlip, 9)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(deliverValue.blipName)
    EndTextCommandSetBlipName(deliverBlip)
end

local function AlertPolice()
    local veh = cache.vehicle
    if veh then
        -- qs-dispatch generic vehicle theft alert
        TriggerServerEvent('qs-dispatch:server:CreateDispatchCall', {
            job = { 'police', 'sheriff', 'lssd', 'sasp' },
            callLocation = GetEntityCoords(cache.ped),
            callCode = { code = '10-90', snippet = 'Fahrzeugdiebstahl' },
            message = 'Fahrzeugdiebstahl gemeldet',
            flashes = false,
            image = nil,
            blip = {
                sprite = 225,
                color = 1,
                scale = 1.2,
                text = 'Fahrzeugdiebstahl',
                flashes = true,
                time = 5000,
            }
        })
    end
end

local function scrapVehicleAnim(time)
    time = time / 1000
    lib.playAnim(cache.ped, 'mp_car_bomb', 'car_bomb_mechanic', 3.0, 3.0, -1, 16, 0, false, false, false)
    local openingDoor = true
    CreateThread(function()
        while openingDoor do
            lib.playAnim(cache.ped, 'mp_car_bomb', 'car_bomb_mechanic', 3.0, 3.0, -1, 16, 0, false, false, false)
            Wait(2000)
            time = time - 2
            if time <= 0 or not isBusy then
                openingDoor = false
                StopAnimTask(cache.ped, 'mp_car_bomb', 'car_bomb_mechanic', 1.0)
            end
        end
    end)
end

local function scrapVehicle()
    local vehicle = cache.vehicle
    if not vehicle or isBusy then return end
    if not currentMission then
        return exports.qbx_core:Notify(locale('error.no_mission'), 'error')
    end

    if cache.seat ~= -1 then
        return exports.qbx_core:Notify(locale('error.not_driver'), 'error')
    end

    local attachedVehicle = GetEntityAttachedToTowTruck(vehicle)
    if not attachedVehicle or attachedVehicle == 0 then
        return exports.qbx_core:Notify("Du hast kein Fahrzeug an den Abschlepper angehängt!", 'error')
    end

    local attachedNetId = NetworkGetNetworkIdFromEntity(attachedVehicle)
    if currentMission.netId ~= attachedNetId then
        return exports.qbx_core:Notify(locale('error.not_target_vehicle'), 'error')
    end

    isBusy = true
    local scrapTime = math.random(28000, 37000)
    scrapVehicleAnim(scrapTime)
    
    if lib.progressBar({
        duration = scrapTime,
        label = locale('text.scrap_vehicle'),
        useWhileDead = false,
        canCancel = true,
        disable = {
            move = true,
            car = true,
            mouse = false,
            combat = true
        }
    }) then
        local success = lib.skillCheck({'easy', 'easy'}, {'e'})
        if success then
            local wheels = GetVehicleNumberOfWheels(attachedVehicle)
            local resp = lib.callback.await('bw_scrapyard:server:scrapVehicle', false, attachedNetId, wheels)
            if resp then
                if DoesEntityExist(attachedVehicle) then
                    DeleteEntity(attachedVehicle)
                end
                if DoesEntityExist(vehicle) then
                    DeleteEntity(vehicle)
                end
                exports.qbx_core:Notify(locale('success.vehicle_scrapped'), 'success')
                cleanupMission()
            else
                exports.qbx_core:Notify(locale('error.scrap_failed'), 'error')
            end
        else
            exports.qbx_core:Notify(locale('error.scrap_failed'), 'error')
        end
    end
    isBusy = false
end

local function requestMission()
    if currentMission then
        exports.qbx_core:Notify(locale('error.already_active'), 'error')
        return
    end

    local success, result = lib.callback.await('bw_scrapyard:server:requestMission', false)
    if success and result then
        currentMission = result
        exports.qbx_core:Notify(locale('success.vehicle_located'), 'success')

        missionBlip = AddBlipForCoord(result.location.x, result.location.y, result.location.z)
        SetBlipSprite(missionBlip, 225)
        SetBlipColour(missionBlip, 1)
        SetBlipRoute(missionBlip, true)
        SetBlipRouteColour(missionBlip, 1)
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentString(locale('text.target_blip'))
        EndTextCommandSetBlipName(missionBlip)
        
        if result.towNetId then
            TriggerEvent('bw_scrapyard:client:giveTowKeys', result.towNetId, result.towPlate)
        end
        
        CreateThread(function()
            local targetVeh = NetToVeh(result.netId)
            local timer = 0
            while (not targetVeh or targetVeh == 0) and timer < 100 do
                Wait(100)
                targetVeh = NetToVeh(result.netId)
                timer = timer + 1
            end
            if targetVeh and targetVeh ~= 0 then
                SetVehicleHandbrake(targetVeh, false)
                SetVehicleEngineOn(targetVeh, false, true, true)
            end
        end)
        
        CreateThread(function()
            local towAttached = false
            while currentMission do
                Wait(1000)
                if not towAttached then
                    local towVeh = NetToVeh(result.towNetId)
                    if DoesEntityExist(towVeh) then
                        local attachedVeh = GetEntityAttachedToTowTruck(towVeh)
                        if attachedVeh and attachedVeh ~= 0 then
                            local attachedNetId = NetworkGetNetworkIdFromEntity(attachedVeh)
                            if attachedNetId == result.netId then
                                towAttached = true
                                if missionBlip then
                                    RemoveBlip(missionBlip)
                                end
                                
                                local deliverValue = config.locations.deliver.coords
                                missionBlip = AddBlipForCoord(deliverValue.x, deliverValue.y, deliverValue.z)
                                SetBlipSprite(missionBlip, 227)
                                SetBlipColour(missionBlip, 5)
                                SetBlipRoute(missionBlip, true)
                                SetBlipRouteColour(missionBlip, 5)
                                BeginTextCommandSetBlipName("STRING")
                                AddTextComponentString("Schrottplatz Ablieferung")
                                EndTextCommandSetBlipName(missionBlip)
                                
                                exports.qbx_core:Notify("Fahrzeug angehängt! Bringe es zum Schrottplatz.", "success")
                            end
                        end
                    end
                end
            end
        end)
    else
        exports.qbx_core:Notify(result or locale('error.no_mission_available'), 'error')
    end
end

RegisterNetEvent('bw_scrapyard:client:giveTowKeys', function(towNetId, towPlate)
    local towVeh = NetToVeh(towNetId)
    
    local timer = 0
    while (not towVeh or towVeh == 0) and timer < 100 do
        Wait(100)
        towVeh = NetToVeh(towNetId)
        timer = timer + 1
    end
    
    if towVeh and towVeh ~= 0 then
        local modelName = GetDisplayNameFromVehicleModel(GetEntityModel(towVeh))
        
        -- Ensure the vehicle has the correct plate client-side before applying keys
        SetVehicleNumberPlateText(towVeh, towPlate)
        
        if GetResourceState('qs-vehiclekeys') == 'started' then
            exports['qs-vehiclekeys']:GiveKeys(towPlate, modelName, true)
        else
            TriggerEvent('qb-vehiclekeys:client:AddKeys', towPlate)
        end
        
        SetVehicleNeedsToBeHotwired(towVeh, false)
        SetVehicleHasBeenOwnedByPlayer(towVeh, true)
        SetVehicleEngineOn(towVeh, true, true, false)
        SetVehicleKeepEngineOnWhenAbandoned(towVeh, true)
        
        Entity(towVeh).state.isHotwired = true
        Entity(towVeh).state.hotwired = true
        
        towBlip = AddBlipForEntity(towVeh)
        SetBlipSprite(towBlip, 477)
        SetBlipColour(towBlip, 5)
        SetBlipScale(towBlip, 0.8)
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentString("Abschlepper")
        EndTextCommandSetBlipName(towBlip)
    end
end)

local function deliverZones()
    local function onEnter()
        if cache.vehicle and not isBusy and currentMission then
            lib.showTextUI(locale('text.disassemble_vehicle'))
        end
    end

    local function onExit()
        lib.hideTextUI()
    end

    local function inside()
        if IsControlJustPressed(0, 38) and not isBusy and currentMission then
            lib.hideTextUI()
            scrapVehicle()
        end
    end

    lib.zones.box({
        coords = config.locations.deliver.coords,
        size = vec3(4, 4, 4),
        rotation = 77.63,
        debug = config.debugPoly,
        inside = inside,
        onEnter = onEnter,
        onExit = onExit
    })
end

local function listZone()
    local model = config.locations.main.pedModel
    local coords = config.locations.main.coords
    lib.requestModel(model, 5000)
    local pedList = CreatePed(4, model, coords.x, coords.y, coords.z - 1, coords.w, false, true)
    SetModelAsNoLongerNeeded(model)
    FreezeEntityPosition(pedList, true)
    SetEntityInvincible(pedList, true)
    SetBlockingOfNonTemporaryEvents(pedList, true)

    exports.ox_target:addLocalEntity(pedList, {
        {
            name = 'scrapyard_mission',
            label = locale('text.request_mission'),
            icon = 'fas fa-clipboard-list',
            distance = 1.5,
            onSelect = requestMission,
            canInteract = function()
                return not currentMission
            end,
        },
        {
            name = 'scrapyard_cancel',
            label = locale('text.cancel_mission'),
            icon = 'fas fa-times',
            distance = 1.5,
            onSelect = function()
                local success = lib.callback.await('bw_scrapyard:server:cancelMission', false)
                if success then
                    exports.qbx_core:Notify(locale('success.mission_canceled'), 'success')
                    cleanupMission()
                end
            end,
            canInteract = function()
                return currentMission ~= nil
            end,
        }
    })
end

local hasInitialized = false
local function init()
    if hasInitialized then return end
    hasInitialized = true
    setLocationsBlip()
    deliverZones()
    listZone()
end

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    init()
end)

CreateThread(function()
    init()
end)

-- Detect entering mission vehicle to call cops
lib.onCache('vehicle', function(value)
    if value and currentMission then
        local netId = NetworkGetNetworkIdFromEntity(value)
        if netId == currentMission.netId then
            if missionBlip then
                RemoveBlip(missionBlip)
                missionBlip = nil
            end
            if math.random(1, 100) <= 50 then -- 50% chance for police alert
                AlertPolice()
            end
        end
    end
end)
