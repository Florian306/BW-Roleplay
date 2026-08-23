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
    local minDistance = 2.0
    local closestTire = nil
    
    local tireBones = {
        [0] = 'wheel_lf',
        [1] = 'wheel_rf',
        [2] = 'wheel_lm1',
        [3] = 'wheel_rm1',
        [4] = 'wheel_lr',
        [5] = 'wheel_rr',
        [45] = 'wheel_lm2',
        [47] = 'wheel_rm2'
    }

    for idx, boneName in pairs(tireBones) do
        if IsVehicleTyreBurst(vehicle, idx, false) then
            local boneIdx = GetEntityBoneIndexByName(vehicle, boneName)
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

    return closestTire
end

lib.callback.register('bw_repairkits:client:useTireKit', function(itemType)
    local ped = cache.ped
    if not ped then return false end

    local coords = GetEntityCoords(ped)
    local vehicle = lib.getClosestVehicle(coords, 3.0, false)
    if not vehicle or vehicle == 0 then
        lib.notify({ title = 'Reifenwechsel', description = 'Kein Fahrzeug in der Nähe!', type = 'error' })
        return false 
    end

    local burstTire = getClosestBurstTire(vehicle, coords)
    if not burstTire then
        lib.notify({ title = 'Reifenwechsel', description = 'Du stehst an keinem kaputten Reifen!', type = 'error' })
        return false
    end

    LocalPlayer.state:set("inv_busy", true, true)
    
    local tireBone = ({[0] = 'wheel_lf', [1] = 'wheel_rf', [2] = 'wheel_lm1', [3] = 'wheel_rm1', [4] = 'wheel_lr', [5] = 'wheel_rr', [45] = 'wheel_lm2', [47] = 'wheel_rm2'})[burstTire]
    local boneIdx = GetEntityBoneIndexByName(vehicle, tireBone)
    local bonePos = GetWorldPositionOfEntityBone(vehicle, boneIdx)
    TaskTurnPedToFaceCoord(ped, bonePos.x, bonePos.y, bonePos.z, 1000)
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

    if success then
        SetVehicleTyreFixed(vehicle, burstTire)
        
        if not spareTires[vehicle] then spareTires[vehicle] = {} end
        spareTires[vehicle][burstTire] = true
        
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
                if spareTires[vehicle] then
                    for tireIdx, hasSpare in pairs(spareTires[vehicle]) do
                        if hasSpare then
                            sleep = 100
                            -- 22.2 m/s = approx 80 km/h
                            local speed = GetEntitySpeed(vehicle)
                            if speed > 23.0 then
                                SetVehicleTyreBurst(vehicle, tireIdx, true, 1000.0)
                                spareTires[vehicle][tireIdx] = nil 
                                lib.notify({ title = 'Reifen geplatzt', description = 'Du bist zu schnell mit dem Notrad gefahren!', type = 'error' })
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
