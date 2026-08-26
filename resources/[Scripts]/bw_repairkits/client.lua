if not lib then print('^1ox_lib must be started before this resource.^0') return end

local activeRepairPromise = nil

local function getFixData(vehicle)
    if not vehicle or vehicle == 0 then return end
    
    -- Detect if engine is in the back (simple check using bone)
    local isBackEngine = false
    local boneIdx = GetEntityBoneIndexByName(vehicle, "engine")
    if boneIdx ~= -1 then
        local bonePos = GetWorldPositionOfEntityBone(vehicle, boneIdx)
        local vehPos = GetEntityCoords(vehicle)
        local fwd = GetEntityForwardVector(vehicle)
        -- If bone is behind center
        local dir = vector3(bonePos.x - vehPos.x, bonePos.y - vehPos.y, bonePos.z - vehPos.z)
        local dot = (dir.x * fwd.x) + (dir.y * fwd.y) + (dir.z * fwd.z)
        if dot < 0 then
            isBackEngine = true
        end
    end

    local distance = isBackEngine and -2.5 or 2.5
    local hoodIndex = isBackEngine and 5 or 4
    local offset = GetOffsetFromEntityInWorldCoords(vehicle, 0, distance, 0)
    
    return isBackEngine, offset, hoodIndex
end

lib.callback.register('bw_repairkits:client:useRepairKit', function(itemType)
    local ped = cache.ped
    if not ped then return false end

    local coords = GetEntityCoords(ped)
    local vehicle = lib.getClosestVehicle(coords, 3.0, false)
    if not vehicle or vehicle == 0 then
        lib.notify({ title = 'Fahrzeug', description = 'Kein Fahrzeug in der Nähe!', type = 'error' })
        return false 
    end

    local isBackEngine, offset, hoodIndex = getFixData(vehicle)
    
    if #(coords - offset) >= 2.5 then
        if isBackEngine then
            lib.notify({ title = 'Reparatur', description = 'Du musst zum Kofferraum (Motor hinten) gehen!', type = 'error' })
        else
            lib.notify({ title = 'Reparatur', description = 'Du musst zur Motorhaube gehen!', type = 'error' })
        end
        return false
    end

    local engineHealth = GetVehicleEngineHealth(vehicle)
    local maxHealth = (itemType == 'repairkit') and 350.0 or 500.0
    local label = (itemType == 'repairkit') and 'Notdürftige Reparatur...' or 'Erweiterte Reparatur...'
    local time = (itemType == 'repairkit') and 10000 or 15000

    if engineHealth >= maxHealth then
        lib.notify({ title = 'Reparatur', description = 'Dieses Repairkit kann das Fahrzeug nicht weiter reparieren. Ruf einen Mechaniker!', type = 'error' })
        return false
    end

    if Entity(vehicle).state.axleBroke then
        lib.notify({ title = 'Totalschaden', description = 'Die Achse ist gebrochen! Ein einfaches Repairkit bringt hier gar nichts mehr.', type = 'error' })
        return false
    end

    LocalPlayer.state:set("inv_busy", true, true)
    
    SetVehicleDoorOpen(vehicle, hoodIndex, false, false)

    TaskStartScenarioInPlace(ped, "PROP_HUMAN_BUM_BIN", 0, true)

    activeRepairPromise = promise.new()
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'startMinigame',
        time = (itemType == 'repairkit') and 60 or 90
    })

    local success = Citizen.Await(activeRepairPromise)

    ClearPedTasks(ped)
    SetVehicleDoorShut(vehicle, hoodIndex, false)

    if success then
        SetVehicleEngineHealth(vehicle, maxHealth)
        
        -- Also fix body health slightly if it's super low, so doors don't fall off immediately, 
        -- but keep it low enough so it still looks damaged.
        if GetVehicleBodyHealth(vehicle) < maxHealth then
            SetVehicleBodyHealth(vehicle, maxHealth)
        end
        
        -- Make sure it's driveable
        SetVehicleUndriveable(vehicle, false)
        
        if itemType == 'repairkit' then
            lib.notify({ title = 'Repariert', description = 'Fahrzeug notdürftig geflickt. Es wird stark qualmen und wenig Leistung haben. Fahr zur Werkstatt!', type = 'success' })
        else
            lib.notify({ title = 'Repariert', description = 'Fahrzeug geflickt. Es qualmt nicht mehr, braucht aber noch einen Mechaniker für die volle Leistung!', type = 'success' })
        end
    end

    LocalPlayer.state:set("inv_busy", false, true)

    return success
end)

local spareTires = {}

local function getClosestBurstTire(vehicle, coords)
    local minDistance = 3.0
    local closestTire = nil
    
    local tireBones = {
        [0] = {'wheel_lf', 'wheel_f'},
        [1] = {'wheel_rf'},
        [2] = {'wheel_lm1'},
        [3] = {'wheel_rm1'},
        [4] = {'wheel_lr', 'wheel_r'},
        [5] = {'wheel_rr'},
        [45] = {'wheel_lm2'},
        [47] = {'wheel_rm2'}
    }

    for idx, bones in pairs(tireBones) do
        if IsVehicleTyreBurst(vehicle, idx, false) or IsVehicleTyreBurst(vehicle, idx, true) then
            local boneIdx = -1
            for _, boneName in ipairs(bones) do
                boneIdx = GetEntityBoneIndexByName(vehicle, boneName)
                if boneIdx ~= -1 then break end
            end
            
            if boneIdx ~= -1 then
                local bonePos = GetWorldPositionOfEntityBone(vehicle, boneIdx)
                local dist = #(coords - bonePos)
                if dist < minDistance then
                    minDistance = dist
                    closestTire = idx
                end
            end
        end
    end

    -- Fallback: If we couldn't find a bone but a tire is burst, just return the first burst tire we find
    if not closestTire then
        for idx, _ in pairs(tireBones) do
            if IsVehicleTyreBurst(vehicle, idx, false) or IsVehicleTyreBurst(vehicle, idx, true) then
                closestTire = idx
                break
            end
        end
    end

    return closestTire
end

lib.callback.register('bw_repairkits:client:useTireKit', function(item)
    local hasJack = exports.ox_inventory:Search('count', 'carjack')
    if hasJack == 0 then
        lib.notify({ title = 'Fehlendes Werkzeug', description = 'Du brauchst einen Wagenheber, um das Auto anzuheben!', type = 'error' })
        return false
    end

    local ped = cache.ped
    local coords = GetEntityCoords(ped)
    local vehicle = GetClosestVehicle(coords.x, coords.y, coords.z, 5.0, 0, 71)

    if vehicle == 0 then
        lib.notify({ title = 'Reifenwechsel', description = 'Kein Fahrzeug in der Nähe!', type = 'error' })
        return false
    end

    local burstTire = getClosestBurstTire(vehicle, coords)
    if not burstTire then
        lib.notify({ title = 'Reifenwechsel', description = 'Du stehst an keinem kaputten Reifen!', type = 'error' })
        return false
    end

    LocalPlayer.state:set("inv_busy", true, true)
    
    local tireBones = {
        [0] = {'wheel_lf', 'wheel_f'},
        [1] = {'wheel_rf'},
        [2] = {'wheel_lm1'},
        [3] = {'wheel_rm1'},
        [4] = {'wheel_lr', 'wheel_r'},
        [5] = {'wheel_rr'},
        [45] = {'wheel_lm2'},
        [47] = {'wheel_rm2'}
    }
    
    local boneIdx = -1
    if tireBones[burstTire] then
        for _, boneName in ipairs(tireBones[burstTire]) do
            boneIdx = GetEntityBoneIndexByName(vehicle, boneName)
            if boneIdx ~= -1 then break end
        end
    end
    
    if boneIdx ~= -1 then
        local bonePos = GetWorldPositionOfEntityBone(vehicle, boneIdx)
        TaskTurnPedToFaceCoord(ped, bonePos.x, bonePos.y, bonePos.z, 1000)
    else
        TaskTurnPedToFaceEntity(ped, vehicle, 1000)
    end
    Wait(1000)

    lib.requestAnimDict('anim@amb@clubhouse@tutorial@bkr_tut_ig3@', 1000)
    TaskPlayAnim(ped, 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@', 'machinic_loop_mechandplayer', 8.0, -8.0, -1, 1, 0, false, false, false)

    activeRepairPromise = promise.new()
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'startTireMinigame',
        time = 45
    })

    local success = Citizen.Await(activeRepairPromise)

    ClearPedTasks(ped)
    FreezeEntityPosition(vehicle, false)

    if success then
        if not NetworkHasControlOfEntity(vehicle) then
            NetworkRequestControlOfEntity(vehicle)
            local timeout = 2000
            while not NetworkHasControlOfEntity(vehicle) and timeout > 0 do
                Wait(100)
                timeout = timeout - 100
            end
        end

        -- Save current states
        local engineHealth = GetVehicleEngineHealth(vehicle)
        local bodyHealth = GetVehicleBodyHealth(vehicle)
        local fuelLevel = GetVehicleFuelLevel(vehicle)
        
        -- Save other burst tires
        local brokenTires = {}
        for i = 0, 7 do
            if i ~= burstTire and IsVehicleTyreBurst(vehicle, i, false) then
                brokenTires[i] = IsVehicleTyreBurst(vehicle, i, true)
            end
        end
        for i = 45, 47 do
            if i ~= burstTire and IsVehicleTyreBurst(vehicle, i, false) then
                brokenTires[i] = IsVehicleTyreBurst(vehicle, i, true)
            end
        end

        -- Save broken windows
        local brokenWindows = {}
        for i = 0, 13 do
            if not IsVehicleWindowIntact(vehicle, i) then
                brokenWindows[i] = true
            end
        end

        -- Save missing doors
        local missingDoors = {}
        for i = 0, 7 do
            if IsVehicleDoorDamaged(vehicle, i) then
                missingDoors[i] = true
            end
        end

        SetVehicleFixed(vehicle)
        
        -- Restore states
        SetVehicleEngineHealth(vehicle, engineHealth)
        SetVehicleBodyHealth(vehicle, bodyHealth)
        SetVehicleFuelLevel(vehicle, fuelLevel)

        -- Re-burst other tires
        for i, completely in pairs(brokenTires) do
            SetVehicleTyreBurst(vehicle, i, completely, 1000.0)
        end

        -- Smash windows again
        for i, _ in pairs(brokenWindows) do
            SmashVehicleWindow(vehicle, i)
        end

        -- Break doors again
        for i, _ in pairs(missingDoors) do
            SetVehicleDoorBroken(vehicle, i, true)
        end
        
        local plate = GetVehicleNumberPlateText(vehicle)
        if plate then
            plate = string.match(plate, "^%s*(.-)%s*$")
            if not spareTires[plate] then spareTires[plate] = {} end
            spareTires[plate][burstTire] = true
        end
        
        lib.notify({ title = 'Reifen gewechselt', description = 'Notrad montiert! Fahr nicht schneller als 80 km/h!', type = 'success' })
    end

    LocalPlayer.state:set("inv_busy", false, true)

    return success
end)

-- Dynamische Drosselung der Motorleistung basierend auf Engine Health
CreateThread(function()
    while true do
        local sleep = 1000
        local ped = cache.ped
        if ped then
            local vehicle = GetVehiclePedIsIn(ped, false)
            if vehicle ~= 0 and GetPedInVehicleSeat(vehicle, -1) == ped then
                local engineHealth = GetVehicleEngineHealth(vehicle)
                -- Nur drosseln, wenn der Motor unter 800 Leben ist (z.B. nach Reparaturkit 350/500)
                if engineHealth < 800.0 and engineHealth > 0.0 then
                    sleep = 0
                    -- Berechne Multiplikator: bei 350 Leben ca. 43% Leistung, bei 500 Leben ca. 62% Leistung
                    local multiplier = (engineHealth / 800.0)
                    
                    if multiplier > 1.0 then multiplier = 1.0 end
                    if multiplier < 0.1 then multiplier = 0.1 end
                    
                    SetVehicleEngineTorqueMultiplier(vehicle, multiplier)
                end
            end
        end
        Wait(sleep)
    end
end)

-- Tire speed limit thread
CreateThread(function()
    while true do
        local sleep = 1000
        local ped = cache.ped
        if ped then
            local vehicle = GetVehiclePedIsIn(ped, false)
            if vehicle ~= 0 and GetPedInVehicleSeat(vehicle, -1) == ped then
                local plate = GetVehicleNumberPlateText(vehicle)
                if plate then
                    plate = string.match(plate, "^%s*(.-)%s*$")
                    if spareTires[plate] then
                        for tireIdx, hasSpare in pairs(spareTires[plate]) do
                            if hasSpare then
                                sleep = 100
                                -- 22.0 m/s = approx 79 km/h
                                local speed = GetEntitySpeed(vehicle)
                                if speed > 22.0 then
                                    print("[bw_repairkits] Popping tire " .. tireIdx .. " because speed > 22.0 with spare tire!")
                                    SetVehicleTyreBurst(vehicle, tireIdx, true, 1000.0)
                                    spareTires[plate][tireIdx] = nil 
                                    lib.notify({ title = 'Reifen geplatzt', description = 'Du bist zu schnell mit dem Notrad gefahren!', type = 'error' })
                                end
                            end
                        end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

RegisterNUICallback('repairResult', function(data, cb)
    SetNuiFocus(false, false)
    if activeRepairPromise then
        activeRepairPromise:resolve(data.success)
        activeRepairPromise = nil
    end
    cb('ok')
end)

-- Realistischer Schaden beim Fahren auf der Felge
CreateThread(function()
    while true do
        local sleep = 1000
        local ped = cache.ped
        if ped then
            local vehicle = GetVehiclePedIsIn(ped, false)
            if vehicle ~= 0 and GetPedInVehicleSeat(vehicle, -1) == ped then
                
                -- Reset axle state if fully repaired by mechanic/admin
                if Entity(vehicle).state.axleBroke and GetVehicleEngineHealth(vehicle) > 900.0 then
                    Entity(vehicle).state:set("axleBroke", false, true)
                end

                local hasRim = false
                
                -- Check standard tires
                for i = 0, 7 do
                    if IsVehicleTyreBurst(vehicle, i, true) then
                        hasRim = true
                        break
                    end
                end
                
                -- Check additional tires
                if not hasRim then
                    for i = 45, 47 do
                        if IsVehicleTyreBurst(vehicle, i, true) then
                            hasRim = true
                            break
                        end
                    end
                end
                
                if hasRim then
                    local speed = GetEntitySpeed(vehicle)
                    -- If driving faster than ~18 km/h on a rim
                    if speed > 5.0 then
                        sleep = 2000
                        
                        -- Damage engine slightly
                        local engineHealth = GetVehicleEngineHealth(vehicle)
                        if engineHealth > 100.0 then
                            SetVehicleEngineHealth(vehicle, engineHealth - math.random(10, 25))
                        end
                        
                        -- Damage body
                        local bodyHealth = GetVehicleBodyHealth(vehicle)
                        if bodyHealth > 100.0 then
                            SetVehicleBodyHealth(vehicle, bodyHealth - math.random(5, 15))
                        end
                        
                        -- Stutter/Stall effect at higher speeds (random chance)
                        if math.random(1, 100) <= 15 and speed > 10.0 then
                            SetVehicleEngineOn(vehicle, false, true, true)
                            Wait(800)
                            SetVehicleEngineOn(vehicle, true, true, false)
                            lib.notify({ title = 'Fahrzeugschaden', description = 'Deine Achse nimmt massiven Schaden!', type = 'warning' })
                        end
                        
                        -- Axle snap event: If vehicle is already heavily damaged, chance to break axle
                        if engineHealth < 300.0 and speed > 10.0 then
                            if math.random(1, 100) <= 10 then
                                SetVehicleEngineHealth(vehicle, -4000.0)
                                SetVehicleUndriveable(vehicle, true)
                                Entity(vehicle).state:set("axleBroke", true, true)
                                lib.notify({ title = 'Totalschaden', description = 'KRACK! Deine Achse ist gebrochen. Hier geht gar nichts mehr!', type = 'error' })
                            end
                        end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

RegisterNetEvent('bw_mechanicjob:client:syncWheelHealth', function(netId, wheelIndex, health)
    if health >= 999.0 then
        if NetworkDoesNetworkIdExist(netId) then
            local veh = NetworkGetEntityFromNetworkId(netId)
            if veh and veh ~= 0 then
                local plate = GetVehicleNumberPlateText(veh)
                if plate then
                    plate = string.match(plate, "^%s*(.-)%s*$")
                    if spareTires[plate] then
                        spareTires[plate][wheelIndex] = nil
                    end
                end
            end
        end
    end
end)
