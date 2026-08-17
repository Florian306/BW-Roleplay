local peds = {}

CreateThread(function()
    for locId, locData in pairs(Config.Locations) do
        lib.requestModel(locData.pedModel)
        local ped = CreatePed(0, locData.pedModel, locData.pedCoords.x, locData.pedCoords.y, locData.pedCoords.z, locData.pedCoords.w, false, false)
        FreezeEntityPosition(ped, true)
        SetEntityInvincible(ped, true)
        SetBlockingOfNonTemporaryEvents(ped, true)
        peds[locId] = ped

        exports.ox_target:addLocalEntity(ped, {
            {
                name = 'bw_carrental_rent_'..locId,
                icon = locData.icon,
                label = locData.label,
                onSelect = function()
                    openRentalMenu(locId)
                end,
                distance = 2.0
            },
            {
                name = 'bw_carrental_return_'..locId,
                icon = 'fa-solid fa-undo',
                label = 'Fahrzeug zurückgeben',
                onSelect = function()
                    returnVehicle(locId)
                end,
                distance = 3.0
            }
        })
        
        local blip = AddBlipForCoord(locData.pedCoords.x, locData.pedCoords.y, locData.pedCoords.z)
        SetBlipSprite(blip, 523)
        SetBlipDisplay(blip, 4)
        SetBlipScale(blip, 0.7)
        SetBlipColour(blip, 3)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentString('Autoverleih')
        EndTextCommandSetBlipName(blip)
    end
end)

function openRentalMenu(locId)
    local locData = Config.Locations[locId]
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'open',
        locId = locId,
        title = locData.label,
        vehicles = Config.Vehicles
    })
end

RegisterNUICallback('closeUI', function(data, cb)
    SetNuiFocus(false, false)
    if cb then cb('ok') end
end)

RegisterNUICallback('rentVehicle', function(data, cb)
    SetNuiFocus(false, false)
    TriggerServerEvent('bw_carrental:server:rentVehicle', data.locId, data.vehIndex)
    if cb then cb('ok') end
end)

function returnVehicle(locId)
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)

    if vehicle == 0 then
        vehicle = lib.getClosestVehicle(GetEntityCoords(ped), 10.0, false)
    end

    if not vehicle or vehicle == 0 then
        exports.qbx_core:Notify('Kein Fahrzeug in der Nähe!', 'error')
        return
    end
    
    local plate = GetVehicleNumberPlateText(vehicle)
    if not plate or not string.match(plate, '^BWRENT') then
        exports.qbx_core:Notify('Das nächste Fahrzeug ist kein Leihwagen!', 'error')
        return
    end

    local engineHealth = GetVehicleEngineHealth(vehicle)
    local bodyHealth = GetVehicleBodyHealth(vehicle)
    local isDamaged = engineHealth < 900.0 or bodyHealth < 900.0

    -- Trigger server to return deposit and delete vehicle securely
    TriggerServerEvent('bw_carrental:server:returnVehicle', NetworkGetNetworkIdFromEntity(vehicle), plate, locId, isDamaged)
end

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        for _, ped in pairs(peds) do
            if DoesEntityExist(ped) then
                DeleteEntity(ped)
            end
        end
    end
end)

RegisterNetEvent('bw_carrental:client:giveKeys', function(plate, model, netId)
    if netId then
        local timeout = 50
        while not NetworkDoesEntityExistWithNetworkId(netId) and timeout > 0 do
            Wait(100)
            timeout = timeout - 1
        end
        
        local vehicle = NetToVeh(netId)
        if DoesEntityExist(vehicle) then
            -- Ensure the client-side plate is updated instantly before qs-vehiclekeys reads it
            SetVehicleNumberPlateText(vehicle, plate)
            
            TriggerEvent('qs-vehiclekeys:client:GiveKeys', netId)
            
            Wait(300)
            
            SetPedIntoVehicle(PlayerPedId(), vehicle, -1)
            SetVehicleEngineOn(vehicle, true, true, false)
            return
        end
    end
    
    exports['qs-vehiclekeys']:GiveKeys(plate, model, true)
end)

RegisterNetEvent('bw_carrental:client:removeKeys', function(plate, model)
    exports['qs-vehiclekeys']:RemoveKeys(plate, model)
end)
