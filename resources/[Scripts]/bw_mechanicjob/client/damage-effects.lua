local effectTimer = 0
VehicleOilTemps = {}-- 1. ENGINE / OVERHEATING EFFECTS
local function applyRadiatorEffects(vehicle, plate)
    local engineHealth = GetVehicleEngineHealth(vehicle)
    if VehicleStatus[plate].radiator <= 80 and VehicleStatus[plate].radiator >= 60 then
        SetVehicleEngineHealth(vehicle, engineHealth - math.random(10, 15))
    elseif VehicleStatus[plate].radiator <= 59 and VehicleStatus[plate].radiator >= 40 then
        SetVehicleEngineHealth(vehicle, engineHealth - math.random(15, 20))
    elseif VehicleStatus[plate].radiator <= 39 and VehicleStatus[plate].radiator >= 20 then
        SetVehicleEngineHealth(vehicle, engineHealth - math.random(20, 30))
    elseif VehicleStatus[plate].radiator <= 19 and VehicleStatus[plate].radiator >= 6 then
        SetVehicleEngineHealth(vehicle, engineHealth - math.random(30, 40))
    else
        SetVehicleEngineHealth(vehicle, engineHealth - math.random(40, 50))
    end
end

local function applyWaterpumpEffects(vehicle, plate)
    -- Waterpump failure causes massive overheating
    local engineHealth = GetVehicleEngineHealth(vehicle)
    SetVehicleEngineHealth(vehicle, engineHealth - math.random(30, 60))
    exports.qbx_core:Notify("Motor überhitzt! Wasserpumpe defekt!", "error")
end

local function applyOilEffects(vehicle, plate)
    local engineHealth = GetVehicleEngineHealth(vehicle)
    if VehicleStatus[plate].oil <= 20 and VehicleStatus[plate].oil >= 10 then
        SetVehicleEngineHealth(vehicle, engineHealth - 15.0)
        exports.qbx_core:Notify("Der Motor läuft unrund, du brauchst dringend neues Öl!", "error")
    elseif VehicleStatus[plate].oil < 10 then
        SetVehicleEngineHealth(vehicle, engineHealth - 40.0)
        exports.qbx_core:Notify("Der Motor nimmt massiven Schaden wegen Ölmangel!", "error")
        if math.random(1, 100) <= 20 then
            SetVehicleEngineOn(vehicle, false, false, true)
            Wait(1000)
            SetVehicleEngineOn(vehicle, true, false, true)
        end
    end
end

local function applyDrivebeltEffects(vehicle, plate)
    local engineHealth = GetVehicleEngineHealth(vehicle)
    SetVehicleEngineHealth(vehicle, engineHealth - math.random(20, 40))
    exports.qbx_core:Notify("Keilriemen quietscht und rutscht durch!", "error")
end

-- 2. STEERING / HANDLING EFFECTS
local function applyAxleEffects(vehicle, plate)
    local severity = 5
    if VehicleStatus[plate].axle < 40 then severity = 15 end
    if VehicleStatus[plate].axle < 10 then severity = 25 end
    for i = 0, 360 do
        Wait(severity)
        SetVehicleSteeringScale(vehicle, i)
    end
end

local function applySteeringEffects(vehicle, plate)
    -- Same as axle, pulls vehicle left or right
    local severity = 10
    if VehicleStatus[plate].steering < 40 then severity = 20 end
    for i = 0, 360 do
        Wait(severity)
        SetVehicleSteeringScale(vehicle, i)
    end
end

local function applySuspensionEffects(vehicle, plate)
    -- Suspension failure causes the car to bounce or scrape
    local speed = GetEntitySpeed(vehicle)
    if speed > 5.0 then
        -- Apply a bump force
        ApplyForceToEntity(vehicle, 1, 0.0, 0.0, 1.5, 0.0, 0.0, 0.0, 0, false, true, true, false, true)
        exports.qbx_core:Notify("Federung ist hinüber, das Auto schlägt durch!", "error")
    end
end

-- 3. STOPPING / DRIVETRAIN EFFECTS
local function applyBrakeEffects(vehicle, plate)
    local waitTime = 1000
    if VehicleStatus[plate].brakes < 40 then waitTime = 5000 end
    if VehicleStatus[plate].brakes < 10 then waitTime = 9000 end
    
    SetVehicleHandbrake(vehicle, true)
    Wait(waitTime)
    SetVehicleHandbrake(vehicle, false)
end

local function applyClutchEffects(vehicle, plate)
    local waitTime = 500
    if VehicleStatus[plate].clutch < 40 then waitTime = 1000 end
    if VehicleStatus[plate].clutch < 10 then waitTime = 1500 end
    
    SetVehicleHandbrake(vehicle, true)
    SetVehicleEngineOn(vehicle, false, false, true)
    SetVehicleUndriveable(vehicle, true)
    Wait(200)
    SetVehicleEngineOn(vehicle, true, false, true)
    SetVehicleUndriveable(vehicle, false)
    for i = 1, 360 do
        SetVehicleSteeringScale(vehicle, i)
        Wait(5)
    end
    Wait(waitTime)
    SetVehicleHandbrake(vehicle, false)
end

local function applyTransmissionEffects(vehicle, plate)
    -- Transmission slips (Neutral gear effect)
    exports.qbx_core:Notify("Getriebe rutscht durch!", "error")
    SetVehicleHandbrake(vehicle, true)
    Wait(1500)
    SetVehicleHandbrake(vehicle, false)
end

-- 4. FUEL / COMBUSTION EFFECTS
local function leakFuel(vehicle, plate)
    local fuel = GetVehicleFuelLevel(vehicle)
    local leakAmt = 2.0
    if VehicleStatus[plate].fuel < 40 then leakAmt = 6.0 end
    if VehicleStatus[plate].fuel < 10 then leakAmt = 10.0 end
    SetVehicleFuelLevel(vehicle, fuel - leakAmt)
end

local function applyFuelpumpEffects(vehicle, plate)
    -- Engine stutters due to lack of fuel pressure
    exports.qbx_core:Notify("Kraftstoffpumpe fällt aus!", "error")
    SetVehicleEngineOn(vehicle, false, false, true)
    Wait(2000)
    SetVehicleEngineOn(vehicle, true, false, true)
end

local function applySparkplugsEffects(vehicle, plate)
    -- Stuttering engine
    SetVehicleEngineOn(vehicle, false, false, true)
    Wait(500)
    SetVehicleEngineOn(vehicle, true, false, true)
    Wait(500)
    SetVehicleEngineOn(vehicle, false, false, true)
    Wait(500)
    SetVehicleEngineOn(vehicle, true, false, true)
end

local function applyExhaustEffects(vehicle, plate)
    -- Loud backfire / stalling
    exports.qbx_core:Notify("Auspuffanlage defekt!", "error")
    SetVehicleEngineOn(vehicle, false, false, true)
    Wait(800)
    SetVehicleEngineOn(vehicle, true, false, true)
end

-- 5. ELECTRONICS / POWER EFFECTS
local function applyBatteryEffects(vehicle, plate)
    -- Complete power loss
    exports.qbx_core:Notify("Batterie leer - kompletter Stromausfall!", "error")
    SetVehicleEngineOn(vehicle, false, false, true)
    SetVehicleLights(vehicle, 1) -- turn off lights
    Wait(3000)
    SetVehicleEngineOn(vehicle, true, false, true)
    SetVehicleLights(vehicle, 0)
end

local function applyAlternatorEffects(vehicle, plate)
    -- Alternator failure drains battery/causes flickering
    exports.qbx_core:Notify("Lichtmaschine defekt, Strom schwankt!", "error")
    for i=1, 5 do
        SetVehicleLights(vehicle, 1)
        Wait(200)
        SetVehicleLights(vehicle, 2)
        Wait(200)
    end
    SetVehicleLights(vehicle, 0)
    SetVehicleEngineOn(vehicle, false, false, true)
    Wait(1000)
    SetVehicleEngineOn(vehicle, true, false, true)
end

local function applyElectronicsEffects(vehicle, plate)
    -- Radio changes, horn honks, lights flicker
    SoundVehicleHornThisFrame(vehicle)
    SetVehicleLights(vehicle, 2)
    Wait(500)
    SetVehicleLights(vehicle, 1)
    Wait(500)
    SetVehicleLights(vehicle, 0)
end

-- 6. AIR / TURBO EFFECTS
local function applyTurboEffects(vehicle, plate)
    -- Loss of power
    exports.qbx_core:Notify("Turbolader ausgefallen - massiver Leistungsverlust!", "error")
    SetVehicleEnginePowerMultiplier(vehicle, 0.2)
    Wait(5000)
    SetVehicleEnginePowerMultiplier(vehicle, 1.0)
end

local function applyAirfilterEffects(vehicle, plate)
    -- Minor loss of power
    SetVehicleEnginePowerMultiplier(vehicle, 0.6)
    Wait(3000)
    SetVehicleEnginePowerMultiplier(vehicle, 1.0)
end


local function applyEffects(vehicle)
    local plate = qbx.getVehiclePlate(vehicle)
    local class = GetVehicleClass(vehicle)
    if class == 13 or class == 21 or class == 16 or class == 15 or class == 14 or not VehicleStatus[plate] then return end

    local chance = math.random(1, 100)
    
    -- We have 21 parts. The original script divided 100 chance among 6 parts (~16 chance each).
    -- Now we have many more parts. Let's just pick one randomly if its condition is low.
    local damagedParts = {}
    
    for part, health in pairs(VehicleStatus[plate]) do
        if part ~= "engine" and part ~= "body" and health <= 30 then -- Trigger effects if health is below 30
            table.insert(damagedParts, part)
        elseif part == "engine" and health <= 300 then
            table.insert(damagedParts, "engine")
        elseif part == "body" and health <= 300 then
            table.insert(damagedParts, "body")
        end
    end
    
    if #damagedParts > 0 then
        local randomPart = damagedParts[math.random(1, #damagedParts)]
        
        if randomPart == "radiator" then applyRadiatorEffects(vehicle, plate)
        elseif randomPart == "axle" then applyAxleEffects(vehicle, plate)
        elseif randomPart == "brakes" then applyBrakeEffects(vehicle, plate)
        elseif randomPart == "clutch" then applyClutchEffects(vehicle, plate)
        elseif randomPart == "fuel" then leakFuel(vehicle, plate)
        elseif randomPart == "oil" then applyOilEffects(vehicle, plate)
        elseif randomPart == "transmission" then applyTransmissionEffects(vehicle, plate)
        elseif randomPart == "suspension" then applySuspensionEffects(vehicle, plate)
        elseif randomPart == "battery" then applyBatteryEffects(vehicle, plate)
        elseif randomPart == "alternator" then applyAlternatorEffects(vehicle, plate)
        elseif randomPart == "sparkplugs" then applySparkplugsEffects(vehicle, plate)
        elseif randomPart == "exhaust" then applyExhaustEffects(vehicle, plate)
        elseif randomPart == "steering" then applySteeringEffects(vehicle, plate)
        elseif randomPart == "electronics" then applyElectronicsEffects(vehicle, plate)
        elseif randomPart == "fuelpump" then applyFuelpumpEffects(vehicle, plate)
        elseif randomPart == "turbo" then applyTurboEffects(vehicle, plate)
        elseif randomPart == "drivebelt" then applyDrivebeltEffects(vehicle, plate)
        elseif randomPart == "airfilter" then applyAirfilterEffects(vehicle, plate)
        elseif randomPart == "waterpump" then applyWaterpumpEffects(vehicle, plate)
        end
    end
end

local function updatePartHealth()
    local veh = cache.vehicle
    if not veh then
        effectTimer = 0
        return 2000
    end

    if IsThisModelABicycle(GetEntityModel(veh)) or cache.seat ~= -1 then
        effectTimer = 0
        return 1000
    end

    local engineHealth = GetVehicleEngineHealth(veh)
    local bodyHealth = GetVehicleBodyHealth(veh)
    local plate = qbx.getVehiclePlate(veh)
    if not VehicleStatus[plate] then
        TriggerServerEvent("vehiclemod:server:setupVehicleStatus", plate, engineHealth, bodyHealth)
    else
        TriggerServerEvent("vehiclemod:server:updatePart", plate, "engine", engineHealth)
        TriggerServerEvent("vehiclemod:server:updatePart", plate, "body", bodyHealth)
        
        -- Check for oil overfill
        if VehicleStatus[plate].oil and VehicleStatus[plate].oil > 100.0 then
            if math.random(1, 100) <= 15 then
                local coords = GetEntityCoords(veh)
                -- Simple smoking effect from engine
                exports.qbx_core:Notify("Motor ist mit Öl überfüllt und verbrennt es!", "error")
                SetVehicleEngineHealth(veh, engineHealth - math.random(10, 20))
            end
        end

        -- Oil Temperature Logic
        if not VehicleOilTemps[plate] then
            VehicleOilTemps[plate] = 20.0 -- ambient start temp
        end
        
        local isEngineOn = GetIsVehicleEngineRunning(veh)
        local rpm = GetVehicleCurrentRpm(veh)
        local oilLevel = VehicleStatus[plate].oil or 100.0
        
        if isEngineOn then
            local targetTemp = 95.0
            if oilLevel < 30.0 then
                targetTemp = 135.0 + (30.0 - oilLevel) * 1.5
            elseif oilLevel < 60.0 then
                targetTemp = 115.0
            end
            
            if VehicleOilTemps[plate] < targetTemp then
                VehicleOilTemps[plate] = VehicleOilTemps[plate] + (0.2 + (rpm * 0.8))
                if VehicleOilTemps[plate] > targetTemp then
                    VehicleOilTemps[plate] = targetTemp
                end
            elseif VehicleOilTemps[plate] > targetTemp then
                VehicleOilTemps[plate] = VehicleOilTemps[plate] - 0.5
            end
        else
            if VehicleOilTemps[plate] > 20.0 then
                VehicleOilTemps[plate] = VehicleOilTemps[plate] - 0.2
                if VehicleOilTemps[plate] < 20.0 then VehicleOilTemps[plate] = 20.0 end
            end
        end
        
        -- Temperature Damage Effects
        if VehicleOilTemps[plate] > 120.0 then
            if math.random(1, 100) <= 5 then
                exports.qbx_core:Notify("Öltemperatur kritisch hoch!", "error")
                SetVehicleEngineHealth(veh, engineHealth - math.random(5, 10))
            end
        end
        if VehicleOilTemps[plate] > 135.0 then
            if math.random(1, 100) <= 15 then
                exports.qbx_core:Notify("Motor überhitzt wegen kochendem Öl!", "error")
                SetVehicleEngineHealth(veh, engineHealth - math.random(15, 25))
            end
        end

        effectTimer = effectTimer + 1
        if effectTimer >= math.random(10, 15) then
            applyEffects(veh)
            effectTimer = 0
        end
    end
end

CreateThread(function()
    while true do
        Wait(1000)
        local wait = updatePartHealth()
        if not wait then wait = 0 end
        Wait(wait)
    end
end)
