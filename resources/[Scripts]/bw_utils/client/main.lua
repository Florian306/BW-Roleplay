RegisterNetEvent('bw_utils:client:deleteVehicle', function(radius)
    local ped = PlayerPedId()
    local pedCoords = GetEntityCoords(ped)
    local vehicles = {}
    
    if radius and radius > 0 then
        vehicles = lib.getNearbyVehicles(pedCoords, radius, true)
    else
        local currentVeh = GetVehiclePedIsIn(ped, false)
        if currentVeh ~= 0 then
            vehicles[1] = { vehicle = currentVeh }
        else
            local closestVeh = lib.getClosestVehicle(pedCoords, 5.0, false)
            if closestVeh then
                vehicles[1] = { vehicle = closestVeh }
            end
        end
    end

    if #vehicles > 0 then
        local netIds = {}
        for i = 1, #vehicles do
            local vehicle = vehicles[i].vehicle
            if DoesEntityExist(vehicle) then
                local plate = GetVehicleNumberPlateText(vehicle)
                local model = GetDisplayNameFromVehicleModel(GetEntityModel(vehicle))
                
                -- Remove keys safely from client using qs-vehiclekeys export
                if exports['qs-vehiclekeys'] then
                    pcall(function()
                        exports['qs-vehiclekeys']:RemoveKeys(plate, model)
                    end)
                end
                
                -- Store netId to send to server
                netIds[#netIds + 1] = NetworkGetNetworkIdFromEntity(vehicle)
            end
        end
        TriggerServerEvent('bw_utils:server:deleteVehicles', netIds)
    else
        lib.notify({
            description = 'Kein Fahrzeug in der Nähe gefunden!',
            type = 'error'
        })
    end
end)

-- Block pistol-whipping / melee punching when armed with a firearm
CreateThread(function()
    while true do
        local sleep = 500
        local ped = PlayerPedId()
        
        -- 6 is the armed type for firearms (excludes melee weapons, throwables, unarmed)
        if IsPedArmed(ped, 6) then
            sleep = 0
            
            -- Disable melee attack actions
            DisableControlAction(0, 140, true) -- INPUT_MELEE_ATTACK_LIGHT (R key)
            DisableControlAction(0, 141, true) -- INPUT_MELEE_ATTACK_HEAVY
            DisableControlAction(0, 142, true) -- INPUT_MELEE_ATTACK_ALTERNATE
            DisableControlAction(0, 263, true) -- INPUT_MELEE_ATTACK1
            DisableControlAction(0, 264, true) -- INPUT_MELEE_ATTACK2
            
            -- If player gets forced into melee combat state, cancel it instantly
            if IsPedInMeleeCombat(ped) then
                ClearPedTasks(ped)
            end
        end
        Wait(sleep)
    end
end)

-- Force First-Person Camera mode when aiming down sights (ADS)
CreateThread(function()
    local isAiming = false
    local previousCamMode = 0

    while true do
        local sleep = 250
        local ped = PlayerPedId()

        -- 6 is armed with firearms
        if IsPedArmed(ped, 6) then
            sleep = 100 -- Increase responsiveness when armed
            
            -- Check if player is aiming (Control 25 is INPUT_AIM, or IsPlayerFreeAiming)
            if IsPlayerFreeAiming(PlayerId()) or IsControlPressed(0, 25) then
                if not isAiming then
                    isAiming = true
                    previousCamMode = GetFollowPedCamViewMode()
                    
                    -- Force first person camera mode (4 is First Person mode in GTA V)
                    if previousCamMode ~= 4 then
                        SetFollowPedCamViewMode(4)
                    end
                end
            else
                if isAiming then
                    isAiming = false
                    -- Restore the player's previous camera view mode
                    if GetFollowPedCamViewMode() == 4 and previousCamMode ~= 4 then
                        SetFollowPedCamViewMode(previousCamMode)
                    end
                end
            end
        else
            if isAiming then
                isAiming = false
                if GetFollowPedCamViewMode() == 4 and previousCamMode ~= 4 then
                    SetFollowPedCamViewMode(previousCamMode)
                end
            end
        end
        Wait(sleep)
    end
end)
