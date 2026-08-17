local config = require 'config.client'
local sharedConfig = require 'config.shared'
local isLoggedIn = LocalPlayer.state.isLoggedIn
local speedActive = false
local isDrunk = false
local spawnedProps = {}
local isBusy = false

local function setLocationsBlip()
    if not config.useBlips then return end
    for _, value in pairs(config.locations) do
        local blip = AddBlipForCoord(value.coords.x, value.coords.y, value.coords.z)
        SetBlipSprite(blip, value.blipIcon)
        SetBlipDisplay(blip, 4)
        SetBlipScale(blip, 0.8)
        SetBlipAsShortRange(blip, true)
        SetBlipColour(blip, 83)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(value.blipName)
        EndTextCommandSetBlipName(blip)
    end
end

-- -----------------
-- Spawn Client-side Station Props (Barrel, Press Bench, Wine Barrels)
-- -----------------

local function spawnStationProps()
    if not config.stationProps then return end
    for _, propData in ipairs(config.stationProps) do
        if IsModelInCdimage(propData.model) then
            RequestModel(propData.model)
            local timeout = 0
            while not HasModelLoaded(propData.model) and timeout < 100 do
                Wait(10)
                timeout = timeout + 1
            end
            if HasModelLoaded(propData.model) then
                local obj = CreateObject(propData.model, propData.coords.x, propData.coords.y, propData.coords.z, false, false, false)
                SetEntityHeading(obj, propData.rotation.z)
                FreezeEntityPosition(obj, true)
                SetEntityCollision(obj, true, true)
                SetModelAsNoLongerNeeded(propData.model)
                table.insert(spawnedProps, obj)
            else
                print("^1[qbx_vineyard] Failed to load prop model: " .. tostring(propData.model) .. "^7")
            end
        else
            print("^1[qbx_vineyard] Invalid prop model: " .. tostring(propData.model) .. "^7")
        end
    end
end

local function cleanUpProps()
    for _, obj in ipairs(spawnedProps) do
        if DoesEntityExist(obj) then
            DeleteObject(obj)
        end
    end
    spawnedProps = {}
end

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        cleanUpProps()
    end
end)

-- -----------------
-- Stage 1: Harvesting Grapes
-- -----------------

local function waspStingEffect()
    -- Briefly knock ped down (physically falls to ground in pain for 1 second)
    SetPedToRagdoll(cache.ped, 1000, 1000, 0, true, true, false)
    -- Deduct 5 HP
    SetEntityHealth(cache.ped, GetEntityHealth(cache.ped) - 5)
    -- Shake screen
    ShakeGameplayCam("SMALL_EXPLOSION_SHAKE", 0.5)
    Wait(1500)
    StopGameplayCamShaking(true)
end

local function pickProcess(success)
    local progressDuration = success and 2000 or 5000
    if lib.progressCircle({
        duration = progressDuration,
        label = locale('progress.pick_grapes'),
        useWhileDead = false,
        canCancel = true,
        disable = {
            move = true,
            car = true,
            mouse = false,
            combat = true
        },
        anim = {
            dict = 'amb@prop_human_bum_bin@idle_a',
            clip = 'idle_a',
            flag = 47
        }
    }) then
        TriggerServerEvent("qbx_vineyard:server:getGrapes", success)
    else
        exports.qbx_core:Notify(locale('task.cancel_task'), 'error')
    end
    ClearPedTasks(cache.ped)
end

local function toPickGrapes()
    if isBusy then return end
    
    if not IsPedInAnyVehicle(cache.ped, true) and IsControlJustReleased(0, 38) then
        isBusy = true
        -- Run skillcheck first to make harvesting active and exciting!
        local success = lib.skillCheck({'easy', 'medium'}, {'e', 'r'})
        if success then
            pickProcess(true)
            isBusy = false
        else
            exports.qbx_core:Notify(locale('task.wasp_sting'), 'error')
            waspStingEffect()
            -- Cooldown: wait 3 seconds before allowing the player to harvest grapes again
            Wait(3000)
            isBusy = false
        end
    end
end

-- -----------------
-- Stage 2: Stomping Grapes (Player climbs inside spawned stomp prop)
-- -----------------

local function stompAction()
    if isBusy then return end
    isBusy = true
    
    lib.callback('qbx_vineyard:server:hasGrapes', false, function(hasItems)
        if not hasItems then
            exports.qbx_core:Notify(locale('error.invalid_items'), 'error')
            isBusy = false
            return
        end
        
        -- Save player original coordinates and heading
        local playerCoords = GetEntityCoords(cache.ped)
        local playerHeading = GetEntityHeading(cache.ped)
        
        -- Teleport player perfectly inside the spawned stomp prop (crate/tub) on the floor
        local stompProp = config.stationProps[1]
        SetEntityCoords(cache.ped, stompProp.coords.x, stompProp.coords.y, stompProp.coords.z + 0.05, false, false, false, true)
        SetEntityHeading(cache.ped, stompProp.rotation.z)
        FreezeEntityPosition(cache.ped, true)
        
        -- Start stomping scenario (smooth native looping jog in place)
        TaskStartScenarioInPlace(cache.ped, "WORLD_HUMAN_JOG", 0, true)
        
        -- Project paint splatter (1030) and blood pool (9001) decals colored purple
        -- isDynamic (19th parameter) is set to true so it projects onto spawned prop entities!
        local stompDecal1 = AddDecal(
            1030, -- splatters_paint
            stompProp.coords.x, stompProp.coords.y, stompProp.coords.z + 0.3, -- Z start above floor
            0.0, 0.0, -1.0, -- project direction: straight down
            0.0, 1.0, 0.0, -- orientation vector
            1.2, 1.2, -- size
            0.4, 0.0, 0.4, -- color (purple)
            0.9, -- opacity
            120.0, -- timeout (2 mins)
            true, -- isLongRange
            true, -- isDynamic (essential for spawned props!)
            false -- useComplexColn
        )
        local stompDecal2 = AddDecal(
            9001, -- solidPool_blood
            stompProp.coords.x, stompProp.coords.y, stompProp.coords.z + 0.3,
            0.0, 0.0, -1.0,
            0.0, 1.0, 0.0,
            1.2, 1.2,
            0.4, 0.0, 0.4,
            0.9,
            120.0,
            true,
            true, -- isDynamic
            false
        )
        
        local stompCount = 0
        local required = sharedConfig.stompCountRequired
        lib.showTextUI(locale('task.stomp_instructions', 0))
        
        while stompCount < required do
            Wait(0)
            DisableControlAction(0, 22, true) -- disable jumping
            if IsDisabledControlJustReleased(0, 22) then -- Stomp only on Spacebar!
                stompCount = stompCount + 1
                PlaySoundFrontend(-1, "Pickup_Handcuffs", "SLOW_MINIGAME_SOUNDS", 1)
                lib.showTextUI(locale('task.stomp_instructions', math.floor((stompCount / required) * 100)))
            end
        end
        
        lib.hideTextUI()
        ClearPedTasks(cache.ped)
        
        -- Remove the projected purple liquid decals immediately when finished
        RemoveDecalsInRange(stompProp.coords.x, stompProp.coords.y, stompProp.coords.z, 2.0)
        ClearPedTasks(cache.ped)
        
        -- Teleport player back out and unfreeze
        FreezeEntityPosition(cache.ped, false)
        SetEntityCoords(cache.ped, playerCoords.x, playerCoords.y, playerCoords.z, false, false, false, true)
        SetEntityHeading(cache.ped, playerHeading)
        
        TriggerServerEvent('qbx_vineyard:server:stompGrapes')
        
        -- Show prompt again immediately so they can press E again without walking away
        lib.showTextUI(config.stationLocations.stomp.text)
        isBusy = false
    end)
end

-- -----------------
-- Stage 3: Pressing Mash
-- -----------------

local function pressAction()
    if isBusy then return end
    isBusy = true
    
    lib.callback('qbx_vineyard:server:hasMash', false, function(hasItems)
        if not hasItems then
            exports.qbx_core:Notify(locale('error.invalid_items'), 'error')
            isBusy = false
            return
        end
        
        local success = lib.skillCheck({'easy', 'easy'}, {'e', 'r'})
        local duration = success and 2000 or 5000
        
        if lib.progressBar({
            duration = duration,
            label = locale('progress.press_mash'),
            useWhileDead = false,
            canCancel = true,
            disable = { car = true, mouse = true, move = true, combat = true },
            anim = {
                dict = 'mp_car_bomb',
                clip = 'car_bomb_mechanic'
            }
        }) then
            TriggerServerEvent('qbx_vineyard:server:pressMash', success)
        else
            exports.qbx_core:Notify(locale('task.cancel_task'), 'error')
        end
        
        -- Show prompt again immediately
        lib.showTextUI(config.stationLocations.press.text)
        isBusy = false
    end)
end

-- -----------------
-- Stage 4: Bottling Wine / Premium Wine
-- -----------------

local function wineProcessing()
    if isBusy then return end
    isBusy = true
    
    lib.callback('qbx_vineyard:server:hasWineIngredients', false, function(hasItems)
        if not hasItems then
            exports.qbx_core:Notify(locale('error.invalid_items'), 'error')
            isBusy = false
            return
        end
        
        local success = lib.skillCheck({'easy', 'medium'}, {'e', 'r'})
        local duration = success and 2000 or 5000
        
        if lib.progressBar({
            duration = duration,
            label = locale('progress.process_wine'),
            useWhileDead = false,
            canCancel = true,
            disable = { car = true, mouse = true, move = true, combat = true },
            anim = {
                dict = 'mp_car_bomb',
                clip = 'car_bomb_mechanic',
                flag = 49
            }
        }) then
            TriggerServerEvent('qbx_vineyard:server:receiveWine', success)
        else
            exports.qbx_core:Notify(locale('task.cancel_task'), 'error')
        end
        ClearPedTasks(cache.ped)
        
        -- Show prompt again immediately
        lib.showTextUI(config.stationLocations.bottle.text)
        isBusy = false
    end)
end

local function premiumWineProcessing()
    if isBusy then return end
    isBusy = true
    
    lib.callback('qbx_vineyard:server:hasPremiumWineIngredients', false, function(hasItems)
        if not hasItems then
            exports.qbx_core:Notify(locale('error.invalid_items'), 'error')
            isBusy = false
            return
        end
        
        local success = lib.skillCheck({'medium', 'hard'}, {'e', 'r'})
        local duration = success and 2500 or 5500
        
        if lib.progressBar({
            duration = duration,
            label = locale('progress.process_premium_wine'),
            useWhileDead = false,
            canCancel = true,
            disable = { car = true, mouse = true, move = true, combat = true },
            anim = {
                dict = 'mp_car_bomb',
                clip = 'car_bomb_mechanic',
                flag = 49
            }
        }) then
            TriggerServerEvent('qbx_vineyard:server:receivePremiumWine', success)
        else
            exports.qbx_core:Notify(locale('task.cancel_task'), 'error')
        end
        ClearPedTasks(cache.ped)
        
        -- Show prompt again immediately
        lib.showTextUI(config.stationLocations.bottle.text)
        isBusy = false
    end)
end

local function processingMenu()
    lib.registerContext({
        id = 'processingMenu',
        title = locale('menu.title'),
        options = {
            {
                title = locale('menu.process_wine_title'),
                description = locale('menu.wine_items_needed', sharedConfig.juiceNeededForWine, sharedConfig.bottlesNeededForWine),
                icon = 'wine-bottle',
                onSelect = wineProcessing
            },
            {
                title = locale('menu.process_premium_wine_title'),
                description = locale('menu.premium_wine_items_needed', sharedConfig.juiceNeededForPremiumWine, sharedConfig.goldGrapesNeeded, sharedConfig.bottlesNeededForPremiumWine),
                icon = 'glass-water',
                onSelect = premiumWineProcessing
            }
        }
    })
    lib.showContext('processingMenu')
end

-- -----------------
-- Usable Items Effects (Stamina Boost, Drunk visual screen + movement)
-- -----------------

RegisterNetEvent('qbx_vineyard:client:useGrapeJuice', function()
    if lib.progressBar({
        duration = 3500,
        label = 'Trinke Traubensaft...',
        useWhileDead = false,
        canCancel = false,
        disable = { move = false, car = false, mouse = false, combat = true },
        anim = {
            dict = 'mp_player_intdrink',
            clip = 'loop_bottle',
            flag = 49
        },
        prop = {
            model = 'prop_ld_flow_bottle',
            bone = 18905,
            pos = vec3(0.12, 0.008, 0.03),
            rot = vec3(240.0, -60.0, 0.0)
        }
    }) then
        exports.qbx_core:Notify(locale('task.drink_juice'), 'success')
        
        if speedActive then return end
        speedActive = true
        CreateThread(function()
            local start = GetGameTimer()
            while GetGameTimer() - start < 30000 do
                SetRunSprintMultiplierForPlayer(PlayerId(), 1.15)
                Wait(0)
            end
            SetRunSprintMultiplierForPlayer(PlayerId(), 1.0)
            speedActive = false
        end)
    end
end)

local function applyDrunkEffect(duration, style, screenEffect)
    if isDrunk then return end
    isDrunk = true
    
    StartScreenEffect(screenEffect, 0, true)
    
    RequestAnimSet(style)
    while not HasAnimSetLoaded(style) do Wait(0) end
    SetPedMovementClipset(cache.ped, style, 0.8)
    
    Wait(duration * 1000)
    
    StopScreenEffect(screenEffect)
    ResetPedMovementClipset(cache.ped, 0.0)
    isDrunk = false
end

RegisterNetEvent('qbx_vineyard:client:useWine', function()
    if lib.progressBar({
        duration = 4000,
        label = 'Trinke Wein...',
        useWhileDead = false,
        canCancel = false,
        disable = { move = false, car = false, mouse = false, combat = true },
        anim = {
            dict = 'mp_player_intdrink',
            clip = 'loop_bottle',
            flag = 49
        },
        prop = {
            model = 'prop_wine_bot_01',
            bone = 18905,
            pos = vec3(0.12, 0.008, 0.03),
            rot = vec3(240.0, -60.0, 0.0)
        }
    }) then
        exports.qbx_core:Notify(locale('task.drink_wine'), 'success')
        applyDrunkEffect(20, 'move_m@drunk@moderateddrunk', 'Drugged')
    end
end)

RegisterNetEvent('qbx_vineyard:client:usePremiumWine', function()
    if lib.progressBar({
        duration = 4500,
        label = 'Trinke Edelwein...',
        useWhileDead = false,
        canCancel = false,
        disable = { move = false, car = false, mouse = false, combat = true },
        anim = {
            dict = 'mp_player_intdrink',
            clip = 'loop_bottle',
            flag = 49
        },
        prop = {
            model = 'prop_wine_bot_02',
            bone = 18905,
            pos = vec3(0.12, 0.008, 0.03),
            rot = vec3(240.0, -60.0, 0.0)
        }
    }) then
        exports.qbx_core:Notify(locale('task.drink_premium_wine'), 'success')
        applyDrunkEffect(40, 'move_m@drunk@verydrunk', 'Drugged')
    end
end)

-- -----------------
-- Target Zones Definition & Initialization (dynamically bound to stationProps)
-- -----------------

-- Stomp Tub Zone
lib.zones.box({
    coords = config.stationProps[1].coords,
    size = config.stationProps[1].size or vec3(3.0, 3.0, 2.0),
    rotation = config.stationProps[1].rotation.z,
    debug = config.debugPoly,
    onExit = function()
        lib.hideTextUI()
    end,
    onEnter = function()
        lib.showTextUI(config.stationLocations.stomp.text)
    end,
    inside = function()
        if IsControlJustReleased(0, 38) then
            stompAction()
        end
    end,
})

-- Press Zone
lib.zones.box({
    coords = config.stationProps[2].coords,
    size = config.stationProps[2].size or vec3(3.0, 3.0, 2.0),
    rotation = config.stationProps[2].rotation.z,
    debug = config.debugPoly,
    onExit = function()
        lib.hideTextUI()
    end,
    onEnter = function()
        lib.showTextUI(config.stationLocations.press.text)
    end,
    inside = function()
        if IsControlJustReleased(0, 38) then
            pressAction()
        end
    end,
})

-- Bottling & Gärtanks Zone
lib.zones.box({
    coords = config.stationProps[3].coords,
    size = config.stationProps[3].size or vec3(3.0, 3.0, 2.2),
    rotation = config.stationProps[3].rotation.z,
    debug = config.debugPoly,
    onExit = function()
        lib.hideTextUI()
    end,
    onEnter = function()
        lib.showTextUI(config.stationLocations.bottle.text)
    end,
    inside = function()
        if IsControlJustReleased(0, 38) then
            processingMenu()
        end
    end
})

-- Grape Reben/Fields Zones
for _, coords in pairs(config.grapeLocations) do
    lib.zones.box({
        coords = coords,
        size = vec3(1, 1, 1),
        rotation = 40,
        debug = config.debugPoly,
        onExit = function()
            lib.hideTextUI()
        end,
        onEnter = function()
            lib.showTextUI(locale("task.start_task"))
        end,
        inside = toPickGrapes,
    })
end

-- Thread to draw markers at grape harvesting spots
CreateThread(function()
    while true do
        local wait = 1000
        local playerCoords = GetEntityCoords(cache.ped)
        for _, coords in pairs(config.grapeLocations) do
            local distance = #(playerCoords - coords)
            if distance < 15.0 then
                wait = 0
                -- Draw floating green downward arrow marker at each grape harvesting spot
                DrawMarker(2, coords.x, coords.y, coords.z + 0.15, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.25, 0.25, 0.25, 100, 220, 100, 180, true, true, 2, false, nil, nil, false)
            end
        end
        Wait(wait)
    end
end)

local function init()
    cleanUpProps()
    setLocationsBlip()
    spawnStationProps()
end

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    isLoggedIn = true
    init()
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    isLoggedIn = false
    cleanUpProps()
end)

-- Start immediately on resource start/restart
CreateThread(function()
    init()
end)