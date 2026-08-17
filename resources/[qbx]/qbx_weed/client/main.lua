---@type WeedSharedConfig
local sharedConfig = require 'config.shared'
---@type WeedClientConfig
local config = require 'config.client'
---@type table<string, WeedPlant[]>
local propertyPlants = {}
---@type WeedPlant[]
local outsidePlants = {}
local spawnedEntities = {}
local destroyingPlants = {} -- Plants currently being destroyed, skip re-spawning
local currentProperty = nil

CreateThread(function()
    exports.ox_inventory:displayMetadata({
        Ertrag = 'Ertrag',
        Wachstum = 'Wachstum'
    })
end)

currentProperty = exports.qbx_core:GetPlayerData()?.metadata?.currentPropertyId
local plantsSpawned = false
local isSpawning = false
local closestTarget = 0

currentProperty = currentProperty and tostring(currentProperty) or nil

local function loadModel(hash)
    if not HasModelLoaded(hash) then
        RequestModel(hash)
        while not HasModelLoaded(hash) do
            Wait(0)
        end
    end
end

local function deletePlantEntity(id)
    if spawnedEntities[id] and DoesEntityExist(spawnedEntities[id]) then
        local entity = spawnedEntities[id]
        NetworkRequestControlOfEntity(entity)
        SetEntityAsMissionEntity(entity, true, true)
        DeleteObject(entity)
        if DoesEntityExist(entity) then
            DeleteEntity(entity)
        end
    end
    spawnedEntities[id] = nil
end

local function spawnPropertyPlants()
    if not currentProperty or isSpawning then return end
    isSpawning = true

    local activeIds = {}
    for i = 1, #propertyPlants[currentProperty] do
        local plant = propertyPlants[currentProperty][i]
        activeIds[plant.id] = true
        local modelHash = joaat(sharedConfig.plants[plant.sort].stages[plant.stage])
        
        -- Prevent double spawning: clean up or reuse any existing stage prop at this location
        for _, propName in ipairs(sharedConfig.stageProps) do
            local propHash = joaat(propName)
            local existingObj = GetClosestObjectOfType(plant.coords.x, plant.coords.y, plant.coords.z, 0.5, propHash, false, false, false)
            if existingObj and DoesEntityExist(existingObj) then
                if propHash == modelHash then
                    spawnedEntities[plant.id] = existingObj
                else
                    SetEntityAsMissionEntity(existingObj, true, true)
                    DeleteObject(existingObj)
                    DeleteEntity(existingObj)
                end
            end
        end
        
        local needsSpawn = true
        if spawnedEntities[plant.id] and DoesEntityExist(spawnedEntities[plant.id]) then
            if GetEntityModel(spawnedEntities[plant.id]) == modelHash then
                needsSpawn = false
            else
                deletePlantEntity(plant.id)
            end
        end

        if needsSpawn then
            loadModel(modelHash)
            local plantProp = CreateObject(modelHash, plant.coords.x, plant.coords.y, plant.coords.z, false, false, false)
            PlaceObjectOnGroundProperly(plantProp)
            FreezeEntityPosition(plantProp, true)
            SetEntityAsMissionEntity(plantProp, false, false)
            spawnedEntities[plant.id] = plantProp
            SetModelAsNoLongerNeeded(modelHash)
        end
    end

    -- Clean up despawned property plants
    for id, entity in pairs(spawnedEntities) do
        if not activeIds[id] then
            deletePlantEntity(id)
        end
    end

    plantsSpawned = true
    isSpawning = false
end

local function spawnOutsidePlants()
    if currentProperty or isSpawning then return end
    isSpawning = true

    local activeIds = {}
    for i = 1, #outsidePlants do
        local plant = outsidePlants[i]
        if destroyingPlants[plant.id] then goto continue end -- Skip plants being destroyed
        activeIds[plant.id] = true
        local modelHash = joaat(sharedConfig.plants[plant.sort].stages[plant.stage])

        -- Prevent double spawning: clean up or reuse any existing stage prop at this location
        for _, propName in ipairs(sharedConfig.stageProps) do
            local propHash = joaat(propName)
            local existingObj = GetClosestObjectOfType(plant.coords.x, plant.coords.y, plant.coords.z, 0.5, propHash, false, false, false)
            if existingObj and DoesEntityExist(existingObj) then
                if propHash == modelHash then
                    spawnedEntities[plant.id] = existingObj
                else
                    SetEntityAsMissionEntity(existingObj, true, true)
                    DeleteObject(existingObj)
                    DeleteEntity(existingObj)
                end
            end
        end

        local needsSpawn = true
        if spawnedEntities[plant.id] and DoesEntityExist(spawnedEntities[plant.id]) then
            if GetEntityModel(spawnedEntities[plant.id]) == modelHash then
                needsSpawn = false
            else
                deletePlantEntity(plant.id)
            end
        end

        if needsSpawn then
            loadModel(modelHash)
            local plantProp = CreateObject(modelHash, plant.coords.x, plant.coords.y, plant.coords.z, false, false, false)
            PlaceObjectOnGroundProperly(plantProp)
            FreezeEntityPosition(plantProp, true)
            SetEntityAsMissionEntity(plantProp, false, false)
            spawnedEntities[plant.id] = plantProp
            SetModelAsNoLongerNeeded(modelHash)
        end
        ::continue::
    end

    -- Clean up despawned outside plants
    for id, entity in pairs(spawnedEntities) do
        if not activeIds[id] then
            deletePlantEntity(id)
        end
    end

    plantsSpawned = true
    isSpawning = false
end

local function despawnPropertyPlants(property)
    if not property or not propertyPlants[property] then return end

    for i = 1, #propertyPlants[property] do
        deletePlantEntity(propertyPlants[property][i].id)
    end

    plantsSpawned = false
end

local function despawnOutsidePlants(property)
    if property then return end

    for i = 1, #outsidePlants do
        deletePlantEntity(outsidePlants[i].id)
    end

    outsidePlants = {}
    plantsSpawned = false
end

local function getPlantFromEntity(entity)
    local entityCoords = GetEntityCoords(entity)
    local tbl = currentProperty and propertyPlants[currentProperty] or outsidePlants
    local closestPlant = nil
    local minDistance = 2.0
    for i = 1, #tbl do
        local plant = tbl[i]
        local distance = #(entityCoords - plant.coords)
        if distance < minDistance then
            minDistance = distance
            closestPlant = plant
        end
    end
    return closestPlant
end

local activeInspectionEntity = nil
local activeInspectionPlant = nil

local function openPlantMenu(entity)
    local plant = getPlantFromEntity(entity)
    if not plant then return end

    if sharedConfig.useCustomNui then
        local sortLabel = sharedConfig.plants[plant.sort].label
        local maxStages = #sharedConfig.plants[plant.sort].stages
        
        SetNuiFocus(true, true)
        SendNUIMessage({
            action = 'openPlant',
            data = {
                id = plant.id,
                sort = plant.sort,
                sortLabel = sortLabel,
                gender = plant.gender,
                stage = plant.stage,
                maxStages = maxStages,
                health = plant.health,
                water = plant.water or 100,
                food = plant.food or 100,
                pests = plant.pests,
                genetics = plant.genetics,
                cloned = plant.cloned,
            }
        })
        activeInspectionEntity = entity
        activeInspectionPlant = plant
        return
    end

    local genderLabel = plant.gender == 'female' and 'Weiblich' or 'Männlich'
    local sortLabel = sharedConfig.plants[plant.sort].label
    local isMaxStage = plant.stage == #sharedConfig.plants[plant.sort].stages
    local statusText = isMaxStage and 'Erntebereit' or ('Wachsend (Stufe %d/%d)'):format(plant.stage, #sharedConfig.plants[plant.sort].stages)

    local pestLabel = 'Kein'
    if plant.pests == 'milben' then
        pestLabel = 'Spinnmilben!'
    elseif plant.pests == 'schimmel' then
        pestLabel = 'Schimmel!'
    end

    local currentWater = plant.water or 100
    local menuOptions = {
        {
            title = 'Informationen',
            description = ('Sorte: %s\nGeschlecht: %s\nBefall: %s\nStatus: %s'):format(sortLabel, genderLabel, pestLabel, statusText),
            icon = 'cannabis',
            readOnly = true,
        },
        {
            title = ('Gesundheit: %d%%'):format(plant.health),
            progress = plant.health,
            colorScheme = plant.health > 50 and 'green' or 'red',
            readOnly = true,
        },
        {
            title = ('Wasserstand: %d%%'):format(currentWater),
            progress = currentWater,
            colorScheme = 'cyan',
            readOnly = true,
        },
        {
            title = ('Nährstoffe: %d%%'):format(plant.food),
            progress = plant.food,
            colorScheme = 'blue',
            readOnly = true,
        }
    }

    if plant.health > 0 then
        -- Action: Water
        menuOptions[#menuOptions + 1] = {
            title = 'Pflanze gießen',
            description = 'Benötigt Wasser',
            icon = 'droplet',
            onSelect = function()
                local hasWater = exports.ox_inventory:Search('count', 'water')
                if hasWater > 0 then
                    local newWater = math.random(15, 30)
                    if lib.progressCircle({
                        duration = 4000,
                        position = 'bottom',
                        label = 'Pflanze gießen...',
                        useWhileDead = false,
                        canCancel = true,
                        disable = { move = true, car = true },
                        anim = { dict = 'timetable@gardener@filling_can', clip = 'gar_ig_5_filling_can' }
                    }) then
                        TriggerServerEvent('qbx_weed:server:carePlant', currentProperty, newWater, 'water', plant.id)
                        TriggerServerEvent('qbx_weed:server:consumeWaterItem')
                        Wait(500)
                        openPlantMenu(entity)
                    else
                        exports.qbx_core:Notify(locale('error.process_canceled'), 'error')
                    end
                else
                    exports.qbx_core:Notify('Du hast kein Wasser dabei!', 'error')
                end
            end
        }

        -- Action: Fertilize
        menuOptions[#menuOptions + 1] = {
            title = 'Pflanze düngen',
            description = 'Benötigt Pflanzennahrung',
            icon = 'leaf',
            onSelect = function()
                local hasNutrition = exports.ox_inventory:Search('count', sharedConfig.items.nutrition)
                if hasNutrition > 0 then
                    local newFood = math.random(15, 30)
                    if lib.progressCircle({
                        duration = 4000,
                        position = 'bottom',
                        label = 'Pflanze düngen...',
                        useWhileDead = false,
                        canCancel = true,
                        disable = { move = true, car = true },
                        anim = { dict = 'amb@world_human_gardener_plant@male@base', clip = 'base' }
                    }) then
                        TriggerServerEvent('qbx_weed:server:carePlant', currentProperty, newFood, 'fertilizer', plant.id)
                        TriggerServerEvent('qbx_weed:server:consumeNutritionItem')
                        Wait(500)
                        openPlantMenu(entity)
                    else
                        exports.qbx_core:Notify(locale('error.process_canceled'), 'error')
                    end
                else
                    exports.qbx_core:Notify('Du hast keine Pflanzennahrung dabei!', 'error')
                end
            end
        }

        -- Action: Harvest
        if isMaxStage then
            menuOptions[#menuOptions + 1] = {
                title = 'Pflanze ernten',
                description = 'Ernte die Blüten ab',
                icon = 'scissors',
                onSelect = function()
                    local hasScissors = exports.ox_inventory:Search('count', 'scissors') or 0
                    if hasScissors < 1 then
                        exports.qbx_core:Notify('Du brauchst eine Schere, um die Pflanze zu ernten!', 'error')
                        return
                    end

                    -- Check for bags beforehand on client (if female plant)
                    if plant.gender ~= 'male' then
                        local emptyBags = exports.ox_inventory:Search('count', sharedConfig.items.emptyBag) or 0
                        if emptyBags < 12 then
                            exports.qbx_core:Notify('Du hast nicht genügend Zip-Beutel dabei (min. 12 benötigt)!', 'error')
                            return
                        end
                    end

                    if lib.progressCircle({
                        duration = 8000,
                        position = 'bottom',
                        label = locale('text.harvesting_plant'),
                        useWhileDead = false,
                        canCancel = true,
                        disable = { move = true, car = true },
                        anim = { dict = 'amb@world_human_gardener_plant@male@base', clip = 'base' }
                    }) then
                        local amount = plant.gender == 'male' and math.random(1, 2) or math.random(1, 6)
                        TriggerServerEvent('qbx_weed:server:harvestPlant', currentProperty, amount, sharedConfig.plants[plant.sort].item, plant.id, plant.coords)
                    else
                        exports.qbx_core:Notify(locale('error.process_canceled'), 'error')
                    end
                end
            }
        end

        -- Action: Speed up growth (Test button)
        menuOptions[#menuOptions + 1] = {
            title = 'Wachstum beschleunigen (Test)',
            description = 'Setzt die Pflanze eine Stufe weiter',
            icon = 'gauge-high',
            onSelect = function()
                TriggerServerEvent('qbx_weed:server:speedUpGrowth', currentProperty, plant.id)
                Wait(500)
                openPlantMenu(entity)
            end
        }
        -- Action: Spray plant (Cure pests)
        if plant.pests and plant.pests ~= "" then
            menuOptions[#menuOptions + 1] = {
                title = 'Pflanze einsprühen',
                description = 'Entferne Schädlinge & Krankheiten',
                icon = 'spray-can',
                onSelect = function()
                    local hasSpray = exports.ox_inventory:Search('count', 'weed_spray') or 0
                    if hasSpray > 0 then
                        if lib.progressCircle({
                            duration = 5000,
                            position = 'bottom',
                            label = 'Pflanzenschutzmittel wird aufgetragen...',
                            useWhileDead = false,
                            canCancel = true,
                            disable = { move = true, car = true },
                            anim = { dict = 'spraycan@paint', clip = 'spraycan_train_01' }
                        }) then
                            TriggerServerEvent('qbx_weed:server:curePlant', currentProperty, plant.id)
                            Wait(500)
                            openPlantMenu(entity)
                        else
                            exports.qbx_core:Notify(locale('error.process_canceled'), 'error')
                        end
                    else
                        exports.qbx_core:Notify('Du hast kein Pflanzenschutzmittel dabei!', 'error')
                    end
                end
            }
        end

        -- Action: Destroy
        menuOptions[#menuOptions + 1] = {
            title = 'Pflanze vernichten',
            description = 'Zerstöre die Pflanze unwiderruflich',
            icon = 'xmark',
            onSelect = function()
                local confirm = lib.alertDialog({
                    header = 'Pflanze vernichten',
                    content = 'Bist du dir sicher, dass du diese Pflanze vernichten möchtest? Das kann nicht rückgängig gemacht werden!',
                    centered = true,
                    cancel = true
                })
                if confirm == 'confirm' then
                    if lib.progressCircle({
                        duration = 5000,
                        position = 'bottom',
                        label = 'Pflanze wird vernichtet...',
                        useWhileDead = false,
                        canCancel = true,
                        disable = { move = true, car = true },
                        anim = { dict = 'amb@world_human_gardener_plant@male@base', clip = 'base' }
                    }) then
                        TriggerServerEvent('qbx_weed:server:removeDeadPlant', currentProperty, plant.id, plant.coords)
                    else
                        exports.qbx_core:Notify(locale('error.process_canceled'), 'error')
                    end
                end
            end
        }
    else
        -- Dead plant action: Remove
        menuOptions[#menuOptions + 1] = {
            title = 'Tote Pflanze entfernen',
            description = 'Beseitige die eingegangene Pflanze',
            icon = 'trash',
            onSelect = function()
                if lib.progressCircle({
                    duration = 8000,
                    position = 'bottom',
                    label = locale('text.removing_the_plant'),
                    useWhileDead = false,
                    canCancel = true,
                    disable = { move = true, car = true },
                    anim = { dict = 'amb@world_human_gardener_plant@male@base', clip = 'base' }
                }) then
                    TriggerServerEvent('qbx_weed:server:removeDeadPlant', currentProperty, plant.id, plant.coords)
                else
                    exports.qbx_core:Notify(locale('error.process_canceled'), 'error')
                end
            end
        }
    end

    lib.registerContext({
        id = 'weed_plant_menu',
        title = 'Cannabis Pflanze',
        options = menuOptions
    })
    lib.showContext('weed_plant_menu')
end


exports('placePlant', function(type, item)
    if LocalPlayer.state.invBusy then return end
    local plyCoords = GetOffsetFromEntityInWorldCoords(cache.ped, 0, 0.75, 0)
    local closestPlant = 0
    for i = 1, #sharedConfig.stageProps do
        if closestPlant == 0 then
            closestPlant = GetClosestObjectOfType(plyCoords.x, plyCoords.y, plyCoords.z, 0.8, joaat(sharedConfig.stageProps[i]), false, false, false)
        end
    end

    if closestPlant ~= 0 then
        return exports.qbx_core:Notify(locale('error.cant_place_here'), 'error')
    end

    LocalPlayer.state:set('invBusy', true, true)
    if lib.progressCircle({
        duration = 8000,
        position = 'bottom',
        label = locale('text.planting'),
        useWhileDead = false,
        canCancel = true,
        disable = {
            move = true,
            car = true,
            mouse = false,
            combat = true,
        },
        anim = {
            dict = 'amb@world_human_gardener_plant@male@base',
            clip = 'base',
        },
    })
    then
        TriggerServerEvent('qbx_weed:server:placePlant', plyCoords, type, currentProperty, item)
        TriggerServerEvent('qbx_weed:server:removeSeed', item.slot, item.name)
    else
        exports.qbx_core:Notify(locale('error.process_canceled'), 'error')
    end

    ClearPedTasks(cache.ped)
    LocalPlayer.state:set('invBusy', false, true)
end)

RegisterNetEvent('qbx_weed:client:useSeed', function(data)
    local seeds = {
        ['weed_skunk_seed'] = 'skunk',
        ['weed_ogkush_seed'] = 'og_kush',
        ['weed_amnesia_seed'] = 'amnesia',
        ['weed_ak47_seed'] = 'ak47',
        ['weed_purplehaze_seed'] = 'purple_haze',
        ['weed_whitewidow_seed'] = 'white_widow',
    }
    local plantSort = seeds[data.name]
    if plantSort then
        exports.qbx_weed:placePlant(plantSort, data)
    end
end)



exports('foodPlant', function()
    if closestTarget == 0 then
        return exports.qbx_core:Notify(locale('error.not_safe_here'), 'error')
    end

    local data = currentProperty and propertyPlants[currentProperty][closestTarget] or outsidePlants[closestTarget]
    local plyDistance = #(GetEntityCoords(cache.ped) - data.coords)
    if plyDistance >= 1.0 then
        return exports.qbx_core:Notify(locale('error.cant_place_here'), 'error')
    end

    if data.food == 100 then
        return exports.qbx_core:Notify(locale('error.not_need_nutrition'), 'error')
    end

    LocalPlayer.state:set('invBusy', true, true)
    if lib.progressCircle({
            duration = math.random(4000, 8000),
            position = 'bottom',
            label = locale('text.feeding_plant'),
            useWhileDead = false,
            canCancel = true,
            disable = {
                move = true,
                car = true,
                mouse = false,
                combat = true,
            },
            anim = {
                dict = 'timetable@gardener@filling_can',
                clip = 'gar_ig_5_filling_can',
            },
        })
    then
        local newFood = math.random(40, 60)
        TriggerServerEvent('qbx_weed:server:foodPlant', currentProperty, newFood, data.sort, data.id)
    else
        exports.qbx_core:Notify(locale('error.process_canceled'), 'error')
    end

    ClearPedTasks(cache.ped)
    LocalPlayer.state:set('invBusy', false, true)
end)

RegisterNetEvent('qbx_core:client:onSetMetaData', function(meta, oldValue, value)
    if meta ~= 'currentPropertyId' then return end

    currentProperty = value and tostring(value) or nil

    if currentProperty then
        despawnOutsidePlants(oldValue)

        Wait(1000)

        local plants = lib.callback.await('qbx_weed:server:getPropertyPlants', false, currentProperty)
        propertyPlants[currentProperty] = plants
        spawnPropertyPlants()
    else
        despawnPropertyPlants(oldValue)

        Wait(1000)

        propertyPlants[oldValue] = nil

        Wait(2000) -- Wait for server to send outsidePlants

        if not currentProperty and table.type(outsidePlants) ~= 'empty' then
            spawnOutsidePlants()
        end
    end
end)

RegisterNetEvent('qbx_weed:client:refreshPropertyPlants', function(property)
    if not currentProperty or currentProperty ~= property then return end

    CreateThread(function()
        local plants = lib.callback.await('qbx_weed:server:getPropertyPlants', false, property)
        propertyPlants[currentProperty] = plants
        spawnPropertyPlants()
    end)
end)

RegisterNetEvent('qbx_weed:client:refreshPlantStats', function()
    if currentProperty then
        local plants = lib.callback.await('qbx_weed:server:getPropertyPlants', false, currentProperty)
        propertyPlants[currentProperty] = plants
        spawnPropertyPlants()
    else
        spawnOutsidePlants()
    end
end)

local allOutsidePlantCoords = {}
local currentClosePlants = {}

local function checkOutsidePlantsDistance(forceUpdate)
    if currentProperty or table.type(allOutsidePlantCoords) == 'empty' then return end

    local closePlants = {}
    local playerCoords = GetEntityCoords(cache.ped)
    for k, v in pairs(allOutsidePlantCoords) do
        if #(playerCoords - v) < config.outsidePlantsDistance then
            closePlants[#closePlants + 1] = k
        end
    end

    local changed = forceUpdate
    if not changed then
        if #closePlants ~= #currentClosePlants then
            changed = true
        else
            table.sort(closePlants)
            for i = 1, #closePlants do
                if closePlants[i] ~= currentClosePlants[i] then
                    changed = true
                    break
                end
            end
        end
    end

    if changed then
        currentClosePlants = closePlants
        if #closePlants > 0 then
            outsidePlants = lib.callback.await('qbx_weed:server:getOutsidePlants', false, closePlants)
            spawnOutsidePlants()
        else
            if table.type(outsidePlants) ~= 'empty' then
                despawnOutsidePlants()
                outsidePlants = {}
            end
        end
    end
end

---@param plants table<number, vector3>
RegisterNetEvent('qbx_weed:client:refreshOutsidePlants', function(plants)
    if source == '' or GetInvokingResource() then return end

    allOutsidePlantCoords = plants

    if currentProperty then
        if table.type(outsidePlants) ~= 'empty' then
            despawnOutsidePlants(currentProperty)
        end
        return
    end

    CreateThread(function()
        checkOutsidePlantsDistance(true)
    end)
end)

CreateThread(function()
    while true do
        Wait(1000)
        checkOutsidePlantsDistance(false)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end

    despawnPropertyPlants(currentProperty)
    despawnOutsidePlants(currentProperty)
end)

CreateThread(function()
    exports.ox_target:addModel(sharedConfig.stageProps, {
        {
            name = 'weed_plant_info',
            icon = 'fa-solid fa-cannabis',
            label = 'Pflanze untersuchen',
            onSelect = function(data)
                openPlantMenu(data.entity)
            end
        }
    })

    Wait(500)
    TriggerServerEvent('qbx_weed:server:requestOutsidePlants')
end)

RegisterNetEvent('qbx_weed:client:openBaggie', function(bagName)
    LocalPlayer.state:set('invBusy', true, true)
    if lib.progressCircle({
        duration = 2000,
        position = 'bottom',
        label = 'Tütchen öffnen...',
        useWhileDead = false,
        canCancel = true,
        disable = { move = false, car = true }
    }) then
        TriggerServerEvent('qbx_weed:server:openBaggie', bagName)
    end
    LocalPlayer.state:set('invBusy', false, true)
end)

RegisterCommand('weedgps', function()
    local plants = lib.callback.await('qbx_weed:server:getMyPlants', false)
    if not plants or #plants == 0 then
        exports.qbx_core:Notify('Du hast aktuell keine aktiven Cannabispflanzen gepflanzt.', 'error')
        return
    end

    local options = {}
    for i = 1, #plants do
        local plant = plants[i]
        local sortLabel = sharedConfig.plants[plant.sort].label
        local isMaxStage = plant.stage == #sharedConfig.plants[plant.sort].stages
        local growthPercent = math.floor((plant.stage / #sharedConfig.plants[plant.sort].stages) * 100)
        local statusText = isMaxStage and 'Erntebereit' or ('Stufe %d (%d%%)'):format(plant.stage, growthPercent)

        options[#options + 1] = {
            title = ('%s (ID: %d)'):format(sortLabel, plant.id),
            description = ('Gesundheit: %d%% | Status: %s'):format(plant.health, statusText),
            icon = 'location-dot',
            onSelect = function()
                SetNewWaypoint(plant.coords.x, plant.coords.y)
                exports.qbx_core:Notify(('Route zu Pflanze #%d (%s) wurde auf dem GPS markiert!'):format(plant.id, sortLabel), 'success')
            end
        }
    end

    lib.registerContext({
        id = 'weed_gps_menu',
        title = 'Deine Cannabispflanzen',
        options = options
    })
    lib.showContext('weed_gps_menu')
end, false)

TriggerEvent('chat:addSuggestion', '/weedgps', 'Zeige eine Liste deiner gepflanzten Cannabispflanzen und markiere sie auf dem GPS.')

RegisterNUICallback('closeUI', function(_, cb)
    SetNuiFocus(false, false)
    activeInspectionEntity = nil
    activeInspectionPlant = nil
    cb('ok')
end)

RegisterNUICallback('crossbreedSeeds', function(data, cb)
    cb('ok')
    TriggerServerEvent('qbx_weed:server:crossbreedSeeds', data.slotA, data.slotB, data.focus)
end)

RegisterNUICallback('plantAction', function(data, cb)
    cb('ok') -- Resolve fetch immediately to prevent cancellation errors on CEF focus changes
    
    CreateThread(function()
        SetNuiFocus(false, false)
        SendNUIMessage({
            action = 'close'
        })
    end)

    local action = data.action
    local plantId = data.plantId
    local entity = activeInspectionEntity
    local plant = activeInspectionPlant
    activeInspectionEntity = nil
    activeInspectionPlant = nil

    if not plant or plant.id ~= plantId or not entity then
        return
    end

    if action == 'water' then
        local hasWater = exports.ox_inventory:Search('count', 'water') or 0
        if hasWater < 1 then
            exports.qbx_core:Notify('Du hast kein Wasser dabei!', 'error')
            return
        end

        if lib.progressCircle({
            duration = 4000,
            position = 'bottom',
            label = 'Pflanze wird gegossen...',
            useWhileDead = false,
            canCancel = true,
            disable = { move = true, car = true },
            anim = { dict = 'weapon@w_sp_jerrycan', clip = 'fire' },
            prop = {
                model = 'prop_wateringcan',
                bone = 57005,
                pos = vec3(0.27, 0.0, -0.23),
                rot = vec3(-75.0, 41.0, 36.0)
            }
        }) then
            TriggerServerEvent('qbx_weed:server:consumeWaterItem')
            TriggerServerEvent('qbx_weed:server:carePlant', currentProperty, 15, 'water', plant.id)
            exports.qbx_core:Notify('Pflanze erfolgreich gegossen!', 'success')
        else
            exports.qbx_core:Notify('Aktion abgebrochen!', 'error')
        end

    elseif action == 'fertilize' then
        local hasNutrition = exports.ox_inventory:Search('count', sharedConfig.items.nutrition) or 0
        if hasNutrition < 1 then
            exports.qbx_core:Notify('Du hast keine Pflanzennahrung dabei!', 'error')
            return
        end

        if lib.progressCircle({
            duration = 4000,
            position = 'bottom',
            label = 'Dünger wird aufgetragen...',
            useWhileDead = false,
            canCancel = true,
            disable = { move = true, car = true },
            anim = { dict = 'amb@world_human_gardener_plant@male@base', clip = 'base' }
        }) then
            TriggerServerEvent('qbx_weed:server:consumeNutritionItem')
            TriggerServerEvent('qbx_weed:server:carePlant', currentProperty, 15, 'food', plant.id)
            exports.qbx_core:Notify('Dünger erfolgreich aufgetragen!', 'success')
        else
            exports.qbx_core:Notify('Aktion abgebrochen!', 'error')
        end

    elseif action == 'spray' then
        local hasSpray = exports.ox_inventory:Search('count', 'weed_spray') or 0
        if hasSpray < 1 then
            exports.qbx_core:Notify('Du hast kein Pflanzenschutzmittel dabei!', 'error')
            return
        end

        if lib.progressCircle({
            duration = 5000,
            position = 'bottom',
            label = 'Pflanzenschutzmittel wird aufgetragen...',
            useWhileDead = false,
            canCancel = true,
            disable = { move = true, car = true },
            anim = { dict = 'amb@world_human_gardener_plant@male@base', clip = 'base' }
        }) then
            TriggerServerEvent('qbx_weed:server:curePlant', currentProperty, plant.id)
        else
            exports.qbx_core:Notify('Aktion abgebrochen!', 'error')
        end

    elseif action == 'cutLeaves' then
        if lib.progressCircle({
            duration = 4000,
            position = 'bottom',
            label = 'Befallene Blätter werden abgeschnitten...',
            useWhileDead = false,
            canCancel = true,
            disable = { move = true, car = true },
            anim = { dict = 'amb@world_human_gardener_plant@male@base', clip = 'base' }
        }) then
            TriggerServerEvent('qbx_weed:server:cutLeaves', currentProperty, plant.id)
        else
            exports.qbx_core:Notify('Aktion abgebrochen!', 'error')
        end

    elseif action == 'clone' then
        local hasScissors = exports.ox_inventory:Search('count', 'scissors') or 0
        if hasScissors < 1 then
            exports.qbx_core:Notify('Du brauchst eine Schere (oder Skalpell), um einen Steckling zu schneiden!', 'error')
            return
        end

        if lib.progressCircle({
            duration = 5000,
            position = 'bottom',
            label = 'Steckling wird abgeschnitten...',
            useWhileDead = false,
            canCancel = true,
            disable = { move = true, car = true },
            anim = { dict = 'amb@world_human_gardener_plant@male@base', clip = 'base' }
        }) then
            local plantItemName = sharedConfig.plants[plant.sort].item
            TriggerServerEvent('qbx_weed:server:cutClone', currentProperty, plantItemName, plant.id)
        else
            exports.qbx_core:Notify('Aktion abgebrochen!', 'error')
        end

    elseif action == 'harvest' then
        local hasScissors = exports.ox_inventory:Search('count', 'scissors') or 0
        if hasScissors < 1 then
            exports.qbx_core:Notify('Du brauchst eine Schere, um die Pflanze zu ernten!', 'error')
            return
        end

        if plant.gender ~= 'male' then
            local emptyBags = exports.ox_inventory:Search('count', sharedConfig.items.emptyBag) or 0
            if emptyBags < 12 then
                exports.qbx_core:Notify('Du hast nicht genügend Zip-Beutel dabei (min. 12 benötigt)!', 'error')
                return
            end
        end

        if lib.progressCircle({
            duration = 8000,
            position = 'bottom',
            label = locale('text.harvesting_plant'),
            useWhileDead = false,
            canCancel = true,
            disable = { move = true, car = true },
            anim = { dict = 'amb@world_human_gardener_plant@male@base', clip = 'base' }
        }) then
            local amount = plant.gender == 'male' and math.random(1, 2) or math.random(1, 6)
            TriggerServerEvent('qbx_weed:server:harvestPlant', currentProperty, amount, sharedConfig.plants[plant.sort].item, plant.id, plant.coords)
        else
            exports.qbx_core:Notify(locale('error.process_canceled'), 'error')
        end

    elseif action == 'destroy' then
        -- Check for lighter item
        if not exports.ox_inventory:GetItemCount('lighter') or exports.ox_inventory:GetItemCount('lighter') < 1 then
            exports.qbx_core:Notify('Du brauchst ein Feuerzeug um die Pflanze zu vernichten!', 'error')
            return
        end

        local confirm = lib.alertDialog({
            header = 'Pflanze vernichten',
            content = 'Bist du dir sicher, dass du diese Pflanze vernichten möchtest? Das kann nicht rückgängig gemacht werden!',
            centered = true,
            cancel = true
        })
        if confirm == 'confirm' then
            -- Mark as being destroyed to prevent re-spawning
            destroyingPlants[plant.id] = true

            lib.requestNamedPtfxAsset('core')
            UseParticleFxAssetNextCall('core')
            local fireParticle = StartParticleFxLoopedAtCoord('ent_sht_flame', plant.coords.x, plant.coords.y, plant.coords.z, 0.0, 0.0, 0.0, 0.3, false, false, false, false)
            
            if lib.progressCircle({
                duration = 5000,
                position = 'bottom',
                label = 'Pflanze wird vernichtet...',
                useWhileDead = false,
                canCancel = true,
                disable = { move = true, car = true },
                anim = { dict = 'amb@world_human_gardener_plant@male@base', clip = 'base' }
            }) then
                StopParticleFxLooped(fireParticle, 0)
                -- Delete prop only after animation completes
                if spawnedEntities[plant.id] and DoesEntityExist(spawnedEntities[plant.id]) then
                    DeleteEntity(spawnedEntities[plant.id])
                    spawnedEntities[plant.id] = nil
                end
                TriggerServerEvent('qbx_weed:server:removeDeadPlant', currentProperty, plant.id, plant.coords)
            else
                StopParticleFxLooped(fireParticle, 0)
                -- Re-allow spawning if canceled
                destroyingPlants[plant.id] = nil
                exports.qbx_core:Notify(locale('error.process_canceled'), 'error')
            end
        end
    elseif action == 'testDisease' then
        TriggerServerEvent('qbx_weed:server:testDisease', currentProperty, plant.id)
    end
end)

-- Botanist NPC for Crossbreeding
CreateThread(function()
    local pedModel = `s_m_m_scientist_01`
    lib.requestModel(pedModel, 5000)
    
    -- Location of the Botanist (Züchter) from config
    local pedCoords = sharedConfig.botanistLocation or vec4(1185.0, 3110.0, 39.5, 90.0)
    
    local botPed = CreatePed(0, pedModel, pedCoords.x, pedCoords.y, pedCoords.z, pedCoords.w, false, false)
    SetEntityInvincible(botPed, true)
    FreezeEntityPosition(botPed, true)
    SetBlockingOfNonTemporaryEvents(botPed, true)
    
    exports.ox_target:addLocalEntity(botPed, {
        {
            name = 'qbx_weed:crossbreed',
            icon = 'fa-solid fa-dna',
            label = 'Labor: Samen kreuzen',
            onSelect = function()
                TriggerEvent('qbx_weed:client:openCrossbreedMenu')
            end
        }
    })
end)

RegisterNetEvent('qbx_weed:client:openCrossbreedMenu', function()
    lib.callback('qbx_weed:server:getSeeds', false, function(seeds)
        if #seeds < 2 then
            exports.qbx_core:Notify('Du brauchst mindestens 2 Samen im Inventar zum Kreuzen!', 'error')
            return
        end
        
        SetNuiFocus(true, true)
        SendNUIMessage({
            action = 'openCrossbreed',
            seeds = seeds
        })
    end)
end)
