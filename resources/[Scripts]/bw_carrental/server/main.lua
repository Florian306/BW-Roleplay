local rentedVehicles = {}

RegisterNetEvent('bw_carrental:server:rentVehicle', function(locId, vehIndex)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local locData = Config.Locations[locId]
    local vehData = Config.Vehicles[vehIndex]
    if not locData or not vehData then return end

    local pedCoords = GetEntityCoords(GetPlayerPed(src))
    if #(pedCoords - locData.pedCoords.xyz) > 10.0 then
        exports.qbx_core:Notify(src, 'Du bist zu weit entfernt!', 'error')
        return
    end

    local totalCost = vehData.price + vehData.deposit

    if player.Functions.RemoveMoney('cash', totalCost, "car-rental") or player.Functions.RemoveMoney('bank', totalCost, "car-rental") then
        local model = joaat(vehData.model)
        local spawnCoords = locData.spawnCoords

        local vehicle = CreateVehicle(model, spawnCoords.x, spawnCoords.y, spawnCoords.z, spawnCoords.w, true, true)
        
        local timeout = 50
        while not DoesEntityExist(vehicle) and timeout > 0 do
            Wait(100)
            timeout = timeout - 1
        end

        if DoesEntityExist(vehicle) then
            local plate = "BWRENT" .. string.format("%02d", math.random(10, 99))
            SetVehicleNumberPlateText(vehicle, plate)
            
            local netId = NetworkGetNetworkIdFromEntity(vehicle)
            rentedVehicles[plate] = {
                owner = src,
                deposit = vehData.deposit,
                netId = netId,
                model = vehData.model
            }
            
            local ent = NetworkGetEntityFromNetworkId(netId)
            SetVehicleDoorsLocked(ent, 1)

            -- qs-vehiclekeys integration
            TriggerClientEvent('bw_carrental:client:giveKeys', src, plate, vehData.model, netId)

            exports.qbx_core:Notify(src, 'Fahrzeug gemietet! Kaution: €'..vehData.deposit, 'success')
        else
            player.Functions.AddMoney('cash', totalCost, "car-rental-refund")
            exports.qbx_core:Notify(src, 'Fehler beim Spawnen des Fahrzeugs. Geld zurückerstattet.', 'error')
        end
    else
        exports.qbx_core:Notify(src, 'Du hast nicht genug Geld! (€'..totalCost..' benötigt)', 'error')
    end
end)

RegisterNetEvent('bw_carrental:server:returnVehicle', function(netId, plate, locId, isDamaged)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local locData = Config.Locations[locId]
    if not locData then return end

    local pedCoords = GetEntityCoords(GetPlayerPed(src))
    if #(pedCoords - locData.pedCoords.xyz) > 20.0 then
        exports.qbx_core:Notify(src, 'Du bist zu weit entfernt!', 'error')
        return
    end

    local rentData = rentedVehicles[plate]
    if rentData and rentData.owner == src and rentData.netId == netId then
        local vehicle = NetworkGetEntityFromNetworkId(netId)
        local modelName = rentData.model
        if DoesEntityExist(vehicle) then
            DeleteEntity(vehicle)
        end
        
        if isDamaged then
            exports.qbx_core:Notify(src, 'Fahrzeug zurückgegeben. Kaution (€'..rentData.deposit..') wegen Schäden einbehalten!', 'error')
        else
            player.Functions.AddMoney('bank', rentData.deposit, "car-rental-deposit-return")
            exports.qbx_core:Notify(src, 'Fahrzeug unbeschädigt zurückgegeben. €'..rentData.deposit..' Kaution erstattet.', 'success')
        end
        
        rentedVehicles[plate] = nil
        
        -- Remove keys
        TriggerClientEvent('bw_carrental:client:removeKeys', src, plate, modelName)
    else
        exports.qbx_core:Notify(src, 'Dieses Fahrzeug gehört dir nicht oder ist kein Mietwagen!', 'error')
    end
end)

AddEventHandler('playerDropped', function(reason)
    local src = source
    for plate, data in pairs(rentedVehicles) do
        if data.owner == src then
            local vehicle = NetworkGetEntityFromNetworkId(data.netId)
            if DoesEntityExist(vehicle) then
                DeleteEntity(vehicle)
            end
            rentedVehicles[plate] = nil
        end
    end
end)
