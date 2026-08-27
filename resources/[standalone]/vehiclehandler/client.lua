if not lib then print('^1ox_lib must be started before this resource.^0') return end
lib.locale()

---@class Handler : OxClass
local Handler = require 'modules.handler'
local Settings <const> = lib.load('data.vehicle')
local Units <const> = Settings.units == 'mph' and 2.23694 or 3.6

local burningVehicles = {}
local smokingVehicles = {}

local function LoadPtfxAsset(dict)
    RequestNamedPtfxAsset(dict)
    local timeout = 0
    while not HasNamedPtfxAssetLoaded(dict) and timeout < 100 do
        Wait(10)
        timeout = timeout + 1
    end
    return HasNamedPtfxAssetLoaded(dict)
end

local function GetEngineBone(vehicle)
    local engineBone = GetEntityBoneIndexByName(vehicle, "engine")
    if engineBone == -1 then
        engineBone = GetEntityBoneIndexByName(vehicle, "bonnet")
    end
    if engineBone == -1 then
        engineBone = 0
    end
    return engineBone
end

---@param vehicle number
local function startThread(vehicle)
    if not vehicle then return end
    if not Handler or Handler:isActive() then return end

    Handler:setActive(true)

    local oxfuel = Handler:isFuelOx()
    local electric = Handler:isElectric()
    local class = Handler:getClass()
    local model = Handler:getModel()

    CreateThread(function()
        while (cache.vehicle == vehicle) and (cache.seat == -1) do

            -- Retrieve latest vehicle data
            local engine, body = Handler:setData({
                ['engine'] = GetVehicleEngineHealth(vehicle),
                ['body'] = GetVehicleBodyHealth(vehicle),
                ['speed'] = GetEntitySpeed(vehicle) * Units
            })

            -- Prevent negative engine health & driveability handler (engine)
            if engine <= 0 then
                -- Don't clamp if vehicle is already burning (fire thread manages this)
                if engine < -100.0 and not burningVehicles[vehicle] then
                    SetVehicleEngineHealth(cache.vehicle, -100.0)
                end

                if IsVehicleDriveable(vehicle, true) then
                    SetVehicleUndriveable(vehicle, true)
                end
            end

            -- Prevent negative body health
            if body < 0 then
                SetVehicleBodyHealth(cache.vehicle, 0.0)
            end

            -- Driveability handler (fuel)
            if not electric and class ~= 14 then
                local fuel = oxfuel and Entity(vehicle).state.fuel or GetVehicleFuelLevel(vehicle)

                if fuel <= 7 then
                    if IsVehicleDriveable(vehicle, true) then
                        SetVehicleUndriveable(vehicle, true)
                    end
                end
            end

            -- Reduce torque after half-life
            if not Handler:isLimited() and engine < 500 then
                Handler:setLimited(true)

                CreateThread(function()
                    while cache.vehicle == vehicle and cache.seat == -1 do
                        local engineLevel = Handler:getData('engine')
                        if engineLevel >= 500 then break end

                        SetVehicleCheatPowerIncrease(vehicle, (engineLevel + 500) / 1100)
                        Wait(1)
                    end

                    Handler:setLimited(false)
                end)
            end

            -- Prevent rotation controls while flipped/airborne
            if Settings.regulated[class] and not Settings.exclusions[model] then
                local offWheels = not IsVehicleOnAllWheels(vehicle)
                local flipped = offWheels and math.abs(GetEntityRoll(vehicle)) > 75.0

                if flipped or IsEntityInAir(vehicle) then
                    if Handler:canControl() then
                        Handler:setControl(false)

                        CreateThread(function()
                            while not Handler:canControl() and cache.seat == -1 do
                                DisableControlAction(2, 59, true) -- Disable left/right
                                DisableControlAction(2, 60, true) -- Disable up/down
                                Wait(1)
                            end

                            if not Handler:canControl() then Handler:setControl(true) end
                        end)
                    end
                else
                    if not Handler:canControl() then Handler:setControl(true) end
                end
            end

            Wait(300)
        end

        Handler:setActive(false)

        -- Retrigger thread if admin spawns a new vehicle while in one
        if cache.vehicle and cache.seat == -1 then
            startThread(cache.vehicle)
        end
    end)
end

CreateThread(function()
    while true do
        Wait(1000)
        local vehicles = GetGamePool('CVehicle')
        for i = 1, #vehicles do
            local vehicle = vehicles[i]
            if DoesEntityExist(vehicle) then
                local engine = GetVehicleEngineHealth(vehicle)
                local class = GetVehicleClass(vehicle)
                -- Avoid running on non-motorized/air vehicles
                if class ~= 13 and class ~= 21 and class ~= 16 and class ~= 15 and class ~= 14 then
                    -- Engine is critically damaged and starts to burn
                    if engine <= 150.0 then
                        -- Turn off smoke if it was smoking, since it is now burning
                        if smokingVehicles[vehicle] then
                            StopParticleFxLooped(smokingVehicles[vehicle], 0)
                            smokingVehicles[vehicle] = nil
                        end

                        if not burningVehicles[vehicle] then
                            -- Set to 0.0 to kill engine but avoid native fire, so our custom PTFX takes over
                            SetVehicleEngineHealth(vehicle, 0.0)
                            SetVehicleEngineOn(vehicle, false, true, true)
                            SetVehicleUndriveable(vehicle, true)

                            local engineBone = GetEngineBone(vehicle)
                            
                            -- 1. Massiver schwarzer Plume-Qualm
                            local blackSmokeFx = nil
                            if LoadPtfxAsset("scr_trevor3") then
                                UseParticleFxAssetNextCall("scr_trevor3")
                                blackSmokeFx = StartParticleFxLoopedOnEntityBone(
                                    "scr_trev3_trailer_plume",
                                    vehicle,
                                    0.0, 0.0, 0.4,       -- Z-Offset leicht über Motorhaube
                                    0.0, 0.0, 0.0,
                                    engineBone,
                                    1.8,                 -- 1.5 - 2.0 reicht hier völlig, da der Effekt riesig ist
                                    false, false, false
                                )
                                SetParticleFxLoopedColour(blackSmokeFx, 0.05, 0.05, 0.05, false)
                                SetParticleFxLoopedAlpha(blackSmokeFx, 1.0)
                            end

                            -- 2. Custom Feuer
                            local fireFx = nil
                            if LoadPtfxAsset("core") then
                                UseParticleFxAssetNextCall("core")
                                fireFx = StartParticleFxLoopedOnEntityBone(
                                    "fire_wrecked_plane",
                                    vehicle,
                                    0.0, 0.0, 0.1,
                                    0.0, 0.0, 0.0,
                                    engineBone,
                                    1.0,              -- Angepasstes Feuer (schlägt gezielt aus dem Motor)
                                    false, false, false
                                )
                            end

                            burningVehicles[vehicle] = {
                                startTime = GetGameTimer(),
                                explosionTime = math.random(600000, 900000), -- Random between 10 and 15 minutes
                                smoke = blackSmokeFx,
                                fire = fireFx,
                                exploded = false
                            }
                        else
                            local data = burningVehicles[vehicle]
                            if not data.exploded then
                                local elapsed = GetGameTimer() - data.startTime

                                -- Keep engine at 0.0 to prevent native fire but keep it dead
                                SetVehicleEngineHealth(vehicle, 0.0)

                                -- Random explosion after 2 to 4 minutes
                                if elapsed >= data.explosionTime then
                                    data.exploded = true
                                    SetVehicleCanEngineOperateOnFire(vehicle, false)
                                    SetDisableVehiclePetrolTankFires(vehicle, false)
                                    if data.smoke then StopParticleFxLooped(data.smoke, 0) end
                                    if data.fire then StopParticleFxLooped(data.fire, 0) end
                                    local coords2 = GetEntityCoords(vehicle)
                                    AddExplosion(coords2.x, coords2.y, coords2.z, 2, 5.0, true, false, 1.0)
                                    SetVehicleEngineHealth(vehicle, -4000.0)
                                end
                            end
                        end
                    -- Engine is damaged but not yet burning (smoke stage)
                    elseif engine <= 400.0 and engine > 150.0 then
                        if not smokingVehicles[vehicle] then
                            local engineBone = GetEngineBone(vehicle)
                            if LoadPtfxAsset("scr_trevor3") then
                                UseParticleFxAssetNextCall("scr_trevor3")
                                local vehSmoke = StartParticleFxLoopedOnEntityBone(
                                    "scr_trev3_trailer_plume",
                                    vehicle,
                                    0.0, 0.0, 0.4,
                                    0.0, 0.0, 0.0,
                                    engineBone,
                                    1.2, -- Vorstufe etwas kleiner
                                    false, false, false
                                )
                                SetParticleFxLoopedColour(vehSmoke, 0.05, 0.05, 0.05, false)
                                SetParticleFxLoopedAlpha(vehSmoke, 0.9)
                                smokingVehicles[vehicle] = vehSmoke
                            end
                        end

                        if burningVehicles[vehicle] then
                            local data = burningVehicles[vehicle]
                            SetVehicleCanEngineOperateOnFire(vehicle, false)
                            SetDisableVehiclePetrolTankFires(vehicle, false)
                            if data.smoke then StopParticleFxLooped(data.smoke, 0) end
                            if data.fire then StopParticleFxLooped(data.fire, 0) end
                            burningVehicles[vehicle] = nil
                        end
                    -- Engine is healthy
                    else
                        if burningVehicles[vehicle] then
                            local data = burningVehicles[vehicle]
                            SetVehicleCanEngineOperateOnFire(vehicle, false)
                            SetDisableVehiclePetrolTankFires(vehicle, false)
                            burningVehicles[vehicle] = nil
                        end
                        if smokingVehicles[vehicle] then
                            StopParticleFxLooped(smokingVehicles[vehicle], 0)
                            smokingVehicles[vehicle] = nil
                        end
                    end
                end
            end
        end

        -- Cleanup nonexistent entities
        for vehicle, fxData in pairs(burningVehicles) do
            if not DoesEntityExist(vehicle) then
                burningVehicles[vehicle] = nil
            end
        end
        for vehicle, fx in pairs(smokingVehicles) do
            if not DoesEntityExist(vehicle) then
                StopParticleFxLooped(fx, 0)
                smokingVehicles[vehicle] = nil
            end
        end
    end
end)

---@param victim number
---@param weapon number | string
AddEventHandler('entityDamaged', function(victim, _, weapon, _)
    if not Handler or not Handler:isActive() then return end
    if victim ~= cache.vehicle then return end
    if GetWeapontypeGroup(weapon) ~= 0 then return end
    if Handler:getClass() == 14 then return end

    -- Damage handler (skip if vehicle is already burning to preserve fire state)
    if burningVehicles[cache.vehicle] then return end
    local bodyDiff = Handler:getData('body') - GetVehicleBodyHealth(cache.vehicle)
    if bodyDiff > 0 then

        -- Calculate latest damage
        local bodyDamage = bodyDiff * Settings.globalmultiplier * Settings.classmultiplier[Handler:getClass()]
        local newEngine = GetVehicleEngineHealth(cache.vehicle) - bodyDamage

        -- Update engine health
        if newEngine > 0 and newEngine ~= Handler:getData('engine') then
            SetVehicleEngineHealth(cache.vehicle, newEngine)
        else
            SetVehicleEngineHealth(cache.vehicle, 0.0)
        end
    end

    -- Impact handler
    local speedDiff = Handler:getData('speed') - (GetEntitySpeed(cache.vehicle) *  Units)
    if speedDiff >= Settings.threshold.speed then

        -- Handle wheel loss
        if Settings.breaktire then
            if bodyDiff >= Settings.threshold.health then
                math.randomseed(GetGameTimer())
                local breakIndex = math.random(0, 1)
                print("[vehiclehandler] Impact breakTire! Popping index: " .. tostring(breakIndex))
                Handler:breakTire(cache.vehicle, breakIndex)
            end
        end

        -- Handle heavy impact (disable vehicle)
        if speedDiff >= Settings.threshold.heavy then
            SetVehicleUndriveable(cache.vehicle, true)
            SetVehicleEngineHealth(cache.vehicle, 0.0)
            SetVehicleEngineOn(cache.vehicle, false, true, false)
        end
    end
end)

---@param fixtype string
---@return boolean | nil success
lib.callback.register('vehiclehandler:basicfix', function(fixtype)
    if not Handler then return end
    return Handler:basicfix(fixtype)
end)

---@return boolean | nil success
lib.callback.register('vehiclehandler:basicwash', function()
    if not Handler then return end
    return Handler:basicwash()
end)

---@return boolean | nil success
lib.callback.register('vehiclehandler:adminfix', function()
    if not Handler or not Handler:isActive() then return end
    return Handler:adminfix()
end)

---@return boolean | nil success
lib.callback.register('vehiclehandler:adminwash', function()
    if not Handler or not Handler:isActive() then return end
    return Handler:adminwash()
end)

---@param newlevel number
---@return boolean | nil success
lib.callback.register('vehiclehandler:adminfuel', function(newlevel)
    if not Handler or not Handler:isActive() then return end
    return Handler:adminfuel(newlevel)
end)

---@param seat number
lib.onCache('seat', function(seat)
    if seat == -1 then
        startThread(cache.vehicle)
    end
end)

CreateThread(function()
    Handler = Handler:new()

    if cache.seat == -1 then
        startThread(cache.vehicle)
    end
end)