

local TRAFFIC_LIGHT_MODELS = {
    [`prop_traffic_01a`] = true,
    [`prop_traffic_01b`] = true,
    [`prop_traffic_01d`] = true,
    [`prop_traffic_02a`] = true,
    [`prop_traffic_03a`] = true,
    [`prop_traffic_lightset_01`] = true
}

local GREEN_PHASE = 10000 -- 10 seconds
local YELLOW_PHASE = 3000 -- 3 seconds
local TOTAL_CYCLE = (GREEN_PHASE + YELLOW_PHASE) * 2 -- 26 seconds total

local lastFineTime = 0
local FINE_COOLDOWN = 10000 -- 10 seconds
local FINE_AMOUNT = 250

local isEmergencyVehicle = function(veh)
    local class = GetVehicleClass(veh)
    if class == 18 then
        return IsVehicleSirenOn(veh)
    end
    return false
end

CreateThread(function()
    while true do
        Wait(500)

        local currentTime = GetNetworkTime() % TOTAL_CYCLE
        local nsState, ewState

        -- Phase 1: NS Green, EW Red
        if currentTime < GREEN_PHASE then
            nsState = 0
            ewState = 1
        -- Phase 2: NS Yellow, EW Red
        elseif currentTime < GREEN_PHASE + YELLOW_PHASE then
            nsState = 2
            ewState = 1
        -- Phase 3: NS Red, EW Green
        elseif currentTime < (GREEN_PHASE * 2) + YELLOW_PHASE then
            nsState = 1
            ewState = 0
        -- Phase 4: NS Red, EW Yellow
        else
            nsState = 1
            ewState = 2
        end

        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)
        local objects = GetGamePool('CObject')

        local veh = GetVehiclePedIsIn(ped, false)
        local isDriver = veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped
        local speed = isDriver and (GetEntitySpeed(veh) * 3.6) or 0
        local isEmerg = isDriver and isEmergencyVehicle(veh) or false
        local vehicleHeading = isDriver and GetEntityHeading(veh) or 0
        local fwd = isDriver and GetEntityForwardVector(veh) or vector3(0,0,0)

        for i=1, #objects do
            local obj = objects[i]
            local model = GetEntityModel(obj)
            
            if TRAFFIC_LIGHT_MODELS[model] then
                local objCoords = GetEntityCoords(obj)
                local dist = #(coords - objCoords)

                local heading = GetEntityHeading(obj)
                local isNS = (heading > 315.0 or heading < 45.0) or (heading > 135.0 and heading < 225.0)
                local state = isNS and nsState or ewState
                
                SetEntityTrafficlightOverride(obj, state)

                -- Red Light Camera Logic
                if isDriver and not isEmerg and speed > 30.0 and dist < 30.0 then
                    if state == 1 then -- If THIS traffic light is RED
                        local angleDiff = math.abs(vehicleHeading - heading)
                        if angleDiff > 180.0 then angleDiff = 360.0 - angleDiff end
                        local facesDriver = angleDiff > 120.0 and angleDiff < 240.0
                        
                        if facesDriver then
                            local toLight = objCoords - coords
                            local dot = (fwd.x * toLight.x) + (fwd.y * toLight.y)
                            
                            if dot > 8.0 then -- Traffic light is at least 8 meters in front of the vehicle
                                if GetGameTimer() - lastFineTime > FINE_COOLDOWN then
                                    lastFineTime = GetGameTimer()
                                    
                                    -- Visual Flash
                                    StartScreenEffect("RaceTurbo", 0, false)
                                    PlaySoundFrontend(-1, "Camera_Shoot", "Phone_Soundset_Default", true)
                                    
                                    -- Notify Server
                                    TriggerServerEvent("bw_trafficlights:server:fine", FINE_AMOUNT)
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end)
