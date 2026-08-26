local config = require 'config.client'
local sharedConfig = require 'config.shared'
local vehicleMeters = -1
local previousVehiclePos = nil
local checkDone = false
DrivingDistance = {}

-- Functions

---@param num number
---@return integer
local function round(num)
    return math.floor(num + 0.5)
end

---@param meters number
---@return Range?
local function getDamageMultiplier(meters)
    local check = round(meters)
    for i = 1, #config.minimalMetersForDamage do
        local v = config.minimalMetersForDamage[i]
        if check >= v.min and check <= v.max then
            return v.multiplier
        end
    end

    local data = config.minimalMetersForDamage[#config.minimalMetersForDamage]
    if check >= data.min then
        return data.multiplier
    end
end

---@param multiplierRange Range
---@param plate string
local function damageParts(multiplierRange, plate)
    local currentData = VehicleStatus[plate]
    for i = 1, #config.damageableParts do
        local partName = config.damageableParts[i]
        local randmultiplier = math.random(multiplierRange.min, multiplierRange.max) / 100
        -- Apply realistic wear rates (e.g. oil degrades faster than engine block)
        local wearRate = sharedConfig.partWearRates and sharedConfig.partWearRates[partName] or 1.0
        randmultiplier = randmultiplier * wearRate
        
        local currentVal = currentData[partName] or 100.0
        local newDamage = 0
        if currentVal - randmultiplier >= 0 then
            newDamage = currentVal - randmultiplier
        end
        TriggerServerEvent('qb-vehicletuning:server:SetPartLevel', plate, partName, newDamage)
        
        if partName == 'oil' then
            -- Degrade oilQuality slightly faster than oil level
            local currentQuality = currentData.oilQuality or 100.0
            local qualityLoss = randmultiplier * 1.5
            local newQuality = currentQuality - qualityLoss
            if newQuality < 0 then newQuality = 0.0 end
            
            TriggerServerEvent('qb-vehicletuning:server:SetPartLevel', plate, 'oilQuality', newQuality)
        end
    end
end

---@param pos vector3
---@param plate string
local function trackDistanceFromPreviousPosition(pos, plate)
    local distance = #(pos - previousVehiclePos)
    local multiplierRange = getDamageMultiplier(vehicleMeters)

    vehicleMeters = vehicleMeters + ((distance / 100) * 325)
    DrivingDistance[plate] = vehicleMeters

    if multiplierRange and math.random(3) == 3 then
        damageParts(multiplierRange, plate)
    end

    local amount = round(DrivingDistance[plate] / 1000)

    TriggerEvent('hud:client:UpdateDrivingMeters', true, amount)
    TriggerServerEvent('qb-vehicletuning:server:UpdateDrivingDistance', DrivingDistance[plate], plate)
end

---Called in thread loop
local function trackDistance()
    local ped = cache.ped
    local veh = cache.vehicle

    if not veh then
        vehicleMeters = -1
        checkDone = false
        previousVehiclePos = nil
        Wait(500)
        return
    end

    local isDriver = cache.seat == -1
    local pos = GetEntityCoords(ped)
    local plate = qbx.getVehiclePlate(veh)

    if not plate then
        Wait(2000)
        return
    end

    if isDriver then
        if not checkDone then
            if vehicleMeters == -1 then
                checkDone = true
                lib.callback('qb-vehicletuning:server:IsVehicleOwned', false, function(IsOwned)
                    if not DrivingDistance[plate] then
                        DrivingDistance[plate] = IsOwned and 0 or math.random(111111, 999999)
                    end
                    vehicleMeters = DrivingDistance[plate]
                end, plate)
            end
        end
        
        if previousVehiclePos and vehicleMeters ~= -1 then
            trackDistanceFromPreviousPosition(pos, plate)
            
            -- Tire Wear Logic
            local speed = GetEntitySpeed(veh) * 3.6 -- km/h
            if speed > 5.0 or IsVehicleInBurnout(veh) then
                local isBurnout = IsVehicleInBurnout(veh)
                local steering = math.abs(GetVehicleSteeringAngle(veh))
                
                -- Base wear per 2 seconds (0.1 = ~5.5 hours to fully wear a tire at normal speed)
                local isBurnout = IsVehicleInBurnout(veh)
                local steeringWear = 0.0
                local burnoutWear = 0.0
                local speedWear = 0.0
                
                -- Determine drive bias for accurate burnout wear
                -- 0.0 = 100% RWD, 1.0 = 100% FWD, 0.5 = 50/50 AWD
                local driveBias = GetVehicleHandlingFloat(veh, 'CHandlingData', 'fDriveBiasFront')
                if type(driveBias) ~= 'number' then driveBias = 0.0 end
                
                if isBurnout then
                    burnoutWear = 10.0
                end
                
                if speed > 120.0 then
                    speedWear = (speed - 120.0) * 0.01
                end
                
                -- Drifting/Cornering wear
                if steering > 15.0 and speed > 50.0 then
                    steeringWear = (steering / 15.0) * (speed / 50.0) * 1.5
                end
                
                local numWheels = GetVehicleNumberOfWheels(veh)
                for i = 0, numWheels - 1 do
                    local currentHealth = GetVehicleWheelHealth(veh, i)
                    if currentHealth > 0.0 and currentHealth <= 1000.0 then
                        local wheelWear = 0.1 -- Base wear
                        
                        -- Add slight random variance (0 to 20%)
                        local variance = 1.0 + (math.random() * 0.2)
                        
                        wheelWear = wheelWear + speedWear
                        
                        -- Front tires (0 and 1) wear out more from steering/drifting
                        if i == 0 or i == 1 then
                            wheelWear = wheelWear + (steeringWear * 1.5)
                            -- Front tires burnout wear based on drive bias (e.g. 1.0 for FWD gets full wear, 0.0 for RWD gets 0 wear)
                            wheelWear = wheelWear + (burnoutWear * driveBias)
                        else
                            -- Rear tires
                            wheelWear = wheelWear + (steeringWear * 0.5)
                            -- Rear tires burnout wear based on inverted drive bias
                            wheelWear = wheelWear + (burnoutWear * (1.0 - driveBias))
                        end
                        
                        -- Apply variance
                        wheelWear = wheelWear * variance
                        
                        local newHealth = currentHealth - wheelWear
                        if newHealth < 0.0 then newHealth = 0.0 end
                        SetVehicleWheelHealth(veh, i, newHealth)
                        
                        -- Force tire burst if health reaches 0
                        if newHealth <= 0.0 and not IsVehicleTyreBurst(veh, i, false) then
                            print("[BW-MechanicJob] Popping tire index " .. tostring(i) .. " because health dropped to " .. tostring(newHealth) .. " (Wear: " .. tostring(wheelWear) .. ")")
                            SetVehicleTyreBurst(veh, i, true, 1000.0)
                        end
                    end
                end
            end
        end
    elseif vehicleMeters == -1 and DrivingDistance[plate] then
        vehicleMeters = DrivingDistance[plate]
    end

    if vehicleMeters ~= -1 and not isDriver and DrivingDistance[plate] then
        local amount = round(DrivingDistance[plate] / 1000)
        TriggerEvent('hud:client:UpdateDrivingMeters', true, amount)
    end

    previousVehiclePos = pos
    Wait(2000)
end

-- Events

---@param amount number
---@param plate string
RegisterNetEvent('qb-vehicletuning:client:UpdateDrivingDistance', function(amount, plate)
    DrivingDistance[plate] = amount
end)

-- Threads

CreateThread(function()
    Wait(500)
    while true do
        trackDistance()
    end
end)
