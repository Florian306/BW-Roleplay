local QBCore = exports['qb-core']:GetCoreObject()
local activeSprays = {}
local isPlacing = false

-- Hex to RGB Normalized Helper (0.0 to 1.0 for AddDecal)
local function HexToRGBNormalized(hex)
    if not hex or type(hex) ~= "string" then return 1.0, 1.0, 1.0 end
    hex = hex:gsub("#","")
    if #hex < 6 then return 1.0, 1.0, 1.0 end
    local r = (tonumber("0x"..hex:sub(1,2)) or 255) / 255.0
    local g = (tonumber("0x"..hex:sub(3,4)) or 255) / 255.0
    local b = (tonumber("0x"..hex:sub(5,6)) or 255) / 255.0
    return r, g, b
end

-- Raycast Helper
local function GetRaycastTarget()
    local camCoords = GetGameplayCamCoord()
    local camRot = GetGameplayCamRot(2)
    local forwardVector = vec3(
        -math.sin(math.rad(camRot.z)) * math.abs(math.cos(math.rad(camRot.x))),
        math.cos(math.rad(camRot.z)) * math.abs(math.cos(math.rad(camRot.x))),
        math.sin(math.rad(camRot.x))
    )
    local rayHandle = StartExpensiveSynchronousShapeTestLosProbe(
        camCoords.x, camCoords.y, camCoords.z,
        camCoords.x + forwardVector.x * Config.MaxRaycastDistance,
        camCoords.y + forwardVector.y * Config.MaxRaycastDistance,
        camCoords.z + forwardVector.z * Config.MaxRaycastDistance,
        1, PlayerPedId(), 0
    )
    local _, hit, endCoords, surfaceNormal, _ = GetShapeTestResult(rayHandle)
    return hit, endCoords, surfaceNormal
end

local sprayDuis = {}
local sprayTxds = {}

local sprayTxdHandle = nil

local function EnsureSprayDUI(spray)
    if sprayDuis[spray.id] then return end
    if not spray.content or spray.content == "" then return end
    
    if not sprayTxdHandle then
        sprayTxdHandle = CreateRuntimeTxd("bw_spray_dict")
    end
    
    local txnName = "spray_txn_" .. spray.id
    local textEscaped = spray.content:gsub(" ", "%%20")
    local colorEscaped = (spray.color or "#ffffff"):gsub("#", "%%23")
    local rot = spray.custom_roll or 0.0
    local url = string.format("nui://bw_spray/html/ui.html?text=%s&color=%s&rot=%s", textEscaped, colorEscaped, tostring(rot))
    
    -- 1024x1024 to give text much more room
    local dui = CreateDui(url, 1024, 1024)
    local duiHandle = GetDuiHandle(dui)
    
    CreateRuntimeTextureFromDuiHandle(sprayTxdHandle, txnName, duiHandle)
    
    sprayDuis[spray.id] = dui
    sprayTxds[spray.id] = {txd = "bw_spray_dict", txn = txnName, readyTime = GetGameTimer() + 1000}
end

local function DestroySprayDUI(sprayId)
    if sprayDuis[sprayId] then
        DestroyDui(sprayDuis[sprayId])
        sprayDuis[sprayId] = nil
        sprayTxds[sprayId] = nil
    end
end

-- Render completely flat 2D Text on Wall Geometry using DUI + DrawMarker
local function DrawSprayDuiMarker(spray)
    if not spray.content or spray.content == "" then return end
    EnsureSprayDUI(spray)
    local tex = sprayTxds[spray.id]
    if not tex then return end
    if GetGameTimer() < (tex.readyTime or 0) then 
        return 
    end

    local nx = spray.rot_x or 0.0
    local ny = spray.rot_y or 1.0
    local nz = spray.rot_z or 0.0
    if nx == 0.0 and ny == 0.0 and nz == 0.0 then ny = 1.0 end
    
    -- Calculate rotation to lay flat against the wall normal
    nz = math.max(-1.0, math.min(1.0, nz)) -- Clamp to prevent NaN
    local pitch = math.deg(math.asin(nz)) + (spray.custom_pitch or 0.0)
    local roll = 0.0
    local yaw = math.deg(math.atan(-nx, ny)) + (spray.custom_yaw or 0.0)

    -- Offset slightly from wall to prevent Z-fighting
    local zOff = 0.015 + (spray.custom_z_offset or 0.0)
    local offsetX = spray.pos_x + (nx * zOff)
    local offsetY = spray.pos_y + (ny * zOff)
    local offsetZ = spray.pos_z + (nz * zOff)
    
    local scale = spray.scale or 1.5

    DrawMarker(
        9, 
        offsetX, offsetY, offsetZ, 
        0.0, 0.0, 0.0, 
        pitch + 90.0, roll, yaw, 
        scale, scale, scale, 
        255, 255, 255, 255, 
        false, false, 2, false, 
        tex.txd, tex.txn, false
    )
end

-- Render Native Spray Paint Decal Background
local function DrawSprayDecal(spray)
    local r, g, b = HexToRGBNormalized(spray.color)
    local nx = spray.rot_x or 0.0
    local ny = spray.rot_y or 1.0
    local nz = spray.rot_z or 0.0

    if nx == 0.0 and ny == 0.0 and nz == 0.0 then
        ny = 1.0
    end

    AddDecal(
        1020, -- GTA V Spray Paint Decal
        spray.pos_x, spray.pos_y, spray.pos_z,
        -nx, -ny, -nz, 
        0.0, 0.0, 1.0, 
        2.2, 2.2,      
        r, g, b,       
        0.95,          
        15.0,          
        false, false, false
    )
end

-- Load All Sprays on Join
local function RefreshActiveSprays()
    QBCore.Functions.TriggerCallback('bw_spray:getActiveSprays', function(sprays)
        activeSprays = sprays or {}
    end)
end

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    RefreshActiveSprays()
end)

AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        RefreshActiveSprays()
    end
end)

RegisterNetEvent('bw_spray:syncNewSpray', function(sprayData)
    table.insert(activeSprays, sprayData)
end)

RegisterNetEvent('bw_spray:syncRemoveSpray', function(sprayId)
    for i, s in ipairs(activeSprays) do
        if s.id == sprayId then
            table.remove(activeSprays, i)
            break
        end
    end
end)

RegisterNetEvent('bw_spray:reloadAllSprays', function()
    RefreshActiveSprays()
end)

-- Main Render Loop (Projecting Decals onto Wall Geometry and Text)
local nextDecalRefresh = 0

-- Main Render Loop
CreateThread(function()
    while true do
        local sleep = 1000
        if #activeSprays > 0 then
            local ped = PlayerPedId()
            local pCoords = GetEntityCoords(ped)

            for _, spray in ipairs(activeSprays) do
                local sprayPos = vec3(spray.pos_x, spray.pos_y, spray.pos_z)
                local dist = #(pCoords - sprayPos)

                if dist <= Config.RenderDistance then
                    sleep = 0
                    
                    -- Draw true 2D text flat on wall
                    DrawSprayDuiMarker(spray)
                else
                    -- Cleanup DUI when out of range to save memory
                    DestroySprayDUI(spray.id)
                end
            end
        end
        Wait(sleep)
    end
end)

-- Start Placement Mode
RegisterNetEvent('bw_spray:startPlacement', function(sprayType)
    if isPlacing then return end

    local textContent = ""
    local sprayColor = "#ffffff"

    if sprayType == 'text' then
        local input = lib.inputDialog('Grafitti Sprayen', {
            { type = 'input', label = 'Grafitti Text', placeholder = 'z.B. LOS SANTOS KINGS', required = true },
            { type = 'select', label = 'Farbe', options = Config.Colors, default = '#ffffff' }
        })
        if not input then return end
        textContent = input[1]
        sprayColor = input[2]
    else
        local input = lib.inputDialog('Wandbild / Poster Anbringen', {
            { type = 'input', label = 'Wandbild Text / Motiv', placeholder = 'z.B. LOS SANTOS', required = true }
        })
        if not input then return end
        textContent = input[1]
    end

    isPlacing = true
    lib.showTextUI('[E] Sprayen | [X] Abbruch\n[Mausrad] Größe | [W/S] Abstand\n[Pfeile] Kippen/Schwenken | [A/D] Drehen (Lenkrad)')

    local previewId = "preview_" .. GetGameTimer()

    CreateThread(function()
        local customScale = 1.5
        local customRoll = 0.0
        local customPitch = 0.0
        local customYaw = 0.0
        local customZOffset = 0.0
        local lastDuiUpdate = 0
        local needsDuiUpdate = false

        while isPlacing do
            Wait(0)
            
            -- Disable Movement and Combat Controls
            DisableControlAction(0, 30, true) -- Move L/R
            DisableControlAction(0, 31, true) -- Move U/D
            DisableControlAction(0, 21, true) -- Sprint
            DisableControlAction(0, 22, true) -- Jump
            DisableControlAction(0, 24, true) -- Attack
            DisableControlAction(0, 25, true) -- Aim
            DisableControlAction(0, 140, true) -- Melee
            
            -- Handle User Input
            local prevRoll = customRoll
            
            if IsControlJustPressed(0, 14) or IsControlPressed(0, 14) then -- Mouse Wheel Up
                customScale = math.min(customScale + 0.05, 5.0)
            end
            if IsControlJustPressed(0, 15) or IsControlPressed(0, 15) then -- Mouse Wheel Down
                customScale = math.max(customScale - 0.05, 0.5)
            end
            
            -- Pfeiltasten L/R: Lenkrad (Roll / CSS)
            if IsControlPressed(0, 174) then 
                customRoll = customRoll - 2.0
            elseif IsControlPressed(0, 175) then 
                customRoll = customRoll + 2.0
            end
            
            -- Pfeiltasten O/U: Kippen (Pitch)
            if IsControlPressed(0, 172) then 
                customPitch = customPitch - 2.0
            elseif IsControlPressed(0, 173) then 
                customPitch = customPitch + 2.0
            end
            
            -- A/D Tasten: Drehtür (Yaw)
            -- Wir nutzen 'not IsControlPressed', falls GTA die Pfeiltasten auf A/D spiegelt!
            if (IsControlPressed(0, 34) or IsDisabledControlPressed(0, 34)) and not IsControlPressed(0, 174) then 
                customYaw = customYaw - 2.0
            elseif (IsControlPressed(0, 35) or IsDisabledControlPressed(0, 35)) and not IsControlPressed(0, 175) then 
                customYaw = customYaw + 2.0
            end
            
            -- W/S Tasten: Wandabstand (Z-Offset)
            if (IsControlPressed(0, 32) or IsDisabledControlPressed(0, 32)) and not IsControlPressed(0, 172) then 
                customZOffset = math.min(customZOffset + 0.005, 1.0)
            elseif (IsControlPressed(0, 33) or IsDisabledControlPressed(0, 33)) and not IsControlPressed(0, 173) then 
                customZOffset = math.max(customZOffset - 0.005, -0.5)
            end
            
            -- If rotation changed, update CSS via DUI Message
            if customRoll ~= prevRoll then
                needsDuiUpdate = true
            end

            local currentTime = GetGameTimer()
            if needsDuiUpdate and sprayDuis[previewId] and currentTime > (lastDuiUpdate or 0) + 30 then
                SendDuiMessage(sprayDuis[previewId], json.encode({
                    action = "updateRotation",
                    rotation = customRoll
                }))
                lastDuiUpdate = currentTime
                needsDuiUpdate = false
            end
            
            local hit, coords, normal = GetRaycastTarget()

            if hit == 1 then
                local placementCoords = coords + (normal * 0.01)
                DrawMarker(28, placementCoords.x, placementCoords.y, placementCoords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.15, 0.15, 0.15, 16, 185, 129, 200, false, false, 2, false, nil, nil, false)

                local previewSpray = {
                    id = previewId,
                    content = textContent,
                    color = sprayColor,
                    pos_x = placementCoords.x, pos_y = placementCoords.y, pos_z = placementCoords.z,
                    rot_x = normal.x, rot_y = normal.y, rot_z = normal.z,
                    scale = customScale,
                    custom_roll = customRoll,
                    custom_pitch = customPitch,
                    custom_yaw = customYaw,
                    custom_z_offset = customZOffset
                }
                
                DrawSprayDuiMarker(previewSpray)

                if IsControlJustPressed(0, 38) then -- E Key
                    isPlacing = false
                    DestroySprayDUI(previewId)
                    lib.hideTextUI()

                    -- Animation
                    local ped = PlayerPedId()
                    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_VEH_CLEANER', 0, true)
                    
                    if lib.progressBar({
                        duration = 5000,
                        label = sprayType == 'text' and 'Sprayt Grafitti...' or 'Bringt Wandbild an...',
                        useReplay = false,
                        canCancel = true,
                        disable = { move = true, car = true }
                    }) then
                        ClearPedTasks(ped)
                        TriggerServerEvent('bw_spray:saveSpray', sprayType, textContent, sprayColor, placementCoords, normal, customScale, customRoll, customPitch, customYaw, customZOffset)
                    else
                        ClearPedTasks(ped)
                    end
                    break
                end
            end

            if IsControlJustPressed(0, 73) then -- X Key
                isPlacing = false
                DestroySprayDUI(previewId)
                lib.hideTextUI()
                break
            end
        end
    end)
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        lib.hideTextUI()
        for id, dui in pairs(sprayDuis) do
            DestroyDui(dui)
        end
    end
end)

-- Cleaning Mode (Remove Spray)
RegisterNetEvent('bw_spray:startCleaning', function()
    local ped = PlayerPedId()
    local pCoords = GetEntityCoords(ped)
    local closestSpray = nil
    local closestDist = 2.5

    for _, s in ipairs(activeSprays) do
        local dist = #(pCoords - vec3(s.pos_x, s.pos_y, s.pos_z))
        if dist < closestDist then
            closestDist = dist
            closestSpray = s
        end
    end

    if not closestSpray then
        lib.notify({ type = 'error', description = 'Kein Grafitti in unmittelbarer Nähe zum Entfernen gefunden!' })
        return
    end

    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_MAID_CLEAN', 0, true)
    if lib.progressBar({
        duration = 4000,
        label = 'Schrubbt Grafitti ab...',
        useReplay = false,
        canCancel = true,
        disable = { move = true, car = true }
    }) then
        ClearPedTasks(ped)
        TriggerServerEvent('bw_spray:removeSpray', closestSpray.id)
    else
        ClearPedTasks(ped)
    end
end)

-- Ox Inventory Client Item Listeners
RegisterNetEvent('bw_spray:useSprayCan', function()
    TriggerEvent('bw_spray:startPlacement', 'text')
end)

RegisterNetEvent('bw_spray:usePoster', function()
    TriggerEvent('bw_spray:startPlacement', 'image')
end)

RegisterNetEvent('bw_spray:useRemover', function()
    TriggerEvent('bw_spray:startCleaning')
end)
