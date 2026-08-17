---@type WeedSharedConfig
local sharedConfig = require 'config.shared'
---@type WeedServerConfig
local config = require 'config.server'

local check = MySQL.query.await("SHOW COLUMNS FROM `weed_plants` LIKE 'water'")
if not check or #check == 0 then
    MySQL.query.await("ALTER TABLE `weed_plants` ADD `water` tinyint NOT NULL DEFAULT 100")
end

MySQL.query.await([[
    CREATE TABLE IF NOT EXISTS `weed_labs` (
        `citizenid` VARCHAR(50) NOT NULL PRIMARY KEY,
        `upgrades` LONGTEXT DEFAULT '{"lighting":1,"watering":1,"ventilation":1}',
        `water` INT DEFAULT 100,
        `power` INT DEFAULT 100
    )
]])

local cachedLabs = {}

local function getLabData(citizenid)
    if cachedLabs[citizenid] then return cachedLabs[citizenid] end
    local db = MySQL.prepare.await('SELECT upgrades, water, power FROM weed_labs WHERE citizenid = ?', { citizenid })
    if db then
        cachedLabs[citizenid] = {
            upgrades = json.decode(db.upgrades),
            water = db.water,
            power = db.power
        }
    else
        local defaultUpgrades = { lighting = 1, watering = 1, ventilation = 1 }
        MySQL.insert.await('INSERT INTO weed_labs (citizenid, upgrades, water, power) VALUES (?, ?, ?, ?)', {
            citizenid, json.encode(defaultUpgrades), 100, 100
        })
        cachedLabs[citizenid] = {
            upgrades = defaultUpgrades,
            water = 100,
            power = 100
        }
    end
    return cachedLabs[citizenid]
end

---@type table<number, vector3>
local outsidePlants = {}

---@param property string
---@return WeedPlant[]
lib.callback.register('qbx_weed:server:getPropertyPlants', function(_, property)
    if sharedConfig.plantsSpawnType == 'outside' then return {} end

    local propertyPlants = {}
    local plants = MySQL.query.await('SELECT * FROM weed_plants WHERE property = ?', { property })

    for i = 1, #plants, 1 do
        local plant = plants[i]
        plant.coords = json.decode(plant.coords)
        plant.coords = vec3(plant.coords.x, plant.coords.y, plant.coords.z)
        propertyPlants[#propertyPlants + 1] = plant
    end

end)

lib.callback.register('qbx_weed:server:getMyPlants', function(source)
    local player = exports.qbx_core:GetPlayer(source)
    if not player then return {} end
    local citizenid = player.PlayerData.citizenid

    local plants = MySQL.query.await('SELECT id, sort, stage, health, coords FROM weed_plants WHERE citizenid = ?', { citizenid })
    local myPlants = {}
    for i = 1, #plants do
        local p = plants[i]
        p.coords = json.decode(p.coords)
        myPlants[#myPlants + 1] = p
    end
    return myPlants
end)

---@param ids number[]
---@return WeedPlant[]
lib.callback.register('qbx_weed:server:getOutsidePlants', function(_, ids)
    if sharedConfig.plantsSpawnType == 'property' then return {} end

    local plants = {}
    for i = 1, #ids do
        local plant = MySQL.prepare.await('SELECT * FROM weed_plants WHERE id = ?', { ids[i] })
        if plant then
            plant.coords = json.decode(plant.coords)
            plant.coords = vec3(plant.coords.x, plant.coords.y, plant.coords.z)
            plants[#plants + 1] = plant
        end
    end

    return plants
end)

---@param coords vector3
---@param sort string
---@param property? string
RegisterNetEvent('qbx_weed:server:placePlant', function(coords, sort, property, item)
    if (property and sharedConfig.plantsSpawnType == 'outside') or (not property and sharedConfig.plantsSpawnType == 'property') then return end

    local player = exports.qbx_core:GetPlayer(source)
    if not player then return end
    local citizenid = player.PlayerData.citizenid

    local gender = math.random(1, 100) <= 75 and 'female' or 'male'
    
    local genetics = { yield = 1.0, speed = 1.0, immunity = 1.0, thc = 10, thirst = 1.0, gen = 1 }
    if item and item.metadata and item.metadata.genetics then
        genetics = item.metadata.genetics
        -- Ensure old clones have all fields
        genetics.immunity = genetics.immunity or (item.metadata.immunity or 1.0)
        genetics.thc = genetics.thc or 10
        genetics.thirst = genetics.thirst or 1.0
        genetics.gen = genetics.gen or 1
        -- Keep original gender if it's a clone
        gender = 'female'
    else
        genetics.yield = math.random(40, 90) / 100.0
        genetics.speed = math.random(40, 90) / 100.0
        genetics.immunity = math.random(40, 90) / 100.0
        genetics.thc = math.random(5, 15)
        genetics.thirst = 1.0
        genetics.gen = 1
    end
    
    local geneticsJson = json.encode(genetics)

    if property then
        MySQL.insert.await('INSERT INTO weed_plants (property, coords, gender, sort, citizenid, genetics) VALUES (?, ?, ?, ?, ?, ?)', { property, json.encode(coords), gender, sort, citizenid, geneticsJson })
        TriggerClientEvent('qbx_weed:client:refreshPropertyPlants', -1, property)
    else
        local id = MySQL.insert.await('INSERT INTO weed_plants (coords, gender, sort, citizenid, genetics) VALUES (?, ?, ?, ?, ?)', { json.encode(coords), gender, sort, citizenid, geneticsJson })
        outsidePlants[id] = coords
        TriggerClientEvent('qbx_weed:client:refreshOutsidePlants', -1, outsidePlants)
    end
end)

---@param property? string
---@param plantId integer
---@param plantCoords vector3
RegisterNetEvent('qbx_weed:server:removeDeadPlant', function(property, plantId, plantCoords)
    if (property and sharedConfig.plantsSpawnType == 'outside') or (not property and sharedConfig.plantsSpawnType == 'property') then return end

    local player = exports.qbx_core:GetPlayer(source)
    if not player then return end

    -- Safe property check: treat nil, empty string, and 0 as equivalent
    local playerProperty = player.PlayerData.metadata.currentPropertyId
    if playerProperty == "" or playerProperty == 0 then playerProperty = nil end
    local targetProperty = property
    if targetProperty == "" or targetProperty == 0 then targetProperty = nil end

    if targetProperty and playerProperty ~= targetProperty then return end

    -- Safe coordinate extraction
    local pCoords
    if type(plantCoords) == 'vector3' then
        pCoords = plantCoords
    elseif type(plantCoords) == 'table' and plantCoords.x then
        pCoords = vec3(plantCoords.x, plantCoords.y, plantCoords.z)
    else
        return
    end

    local pedCoords = GetEntityCoords(GetPlayerPed(player.PlayerData.source))
    if #(pedCoords - pCoords) > 10.0 then return end -- Increased check range to 10.0 for safety

    MySQL.prepare.await('DELETE FROM weed_plants WHERE id = ?', { plantId })
    if property then
        TriggerClientEvent('qbx_weed:client:refreshPropertyPlants', -1, property)
    else
        outsidePlants[plantId] = nil
        TriggerClientEvent('qbx_weed:client:refreshOutsidePlants', -1, outsidePlants)
    end
end)

---@param plant WeedPlant
local function checkPlantFood(plant)
    -- Fetch current water if not provided
    local currentWater = plant.water or 100
    if not plant.water then
        local res = MySQL.prepare.await('SELECT water FROM weed_plants WHERE id = ?', { plant.id })
        if res then currentWater = res end
    end

    -- If stage or sort is not provided (which might happen if queried without them), fetch them
    local currentStage = plant.stage
    local currentSort = plant.sort
    if not plant.stage or not plant.sort then
        local res = MySQL.prepare.await('SELECT stage, sort FROM weed_plants WHERE id = ?', { plant.id })
        if res then
            currentStage = res.stage
            currentSort = res.sort
        end
    end

    local genData = plant.genetics and json.decode(plant.genetics) or { yield = 1.0, speed = 1.0, immunity = 1.0, thc = 10, thirst = 1.0 }

    local foodLoss = 1
    local waterLoss = 1 * (genData.thirst or 1.0)

    local currentWater = plant.water or 100
    local citizenId = string.match(plant.property or "", "growhouse_(.+)")
    if citizenId then
        local lab = getLabData(citizenId)
        -- If auto-watering is Lvl 3 and lab has water, auto refill plant water
        if lab.upgrades.watering == 3 and currentWater < 90 and lab.water > 0 then
            currentWater = 100
            lab.water = math.max(0, lab.water - 0.5)
        end
        -- Drip lines (Lvl 2) reduce water consumption loss by half
        if lab.upgrades.watering == 2 then
            waterLoss = 0.5
        end
    end

    if currentStage and currentSort then
        local isMaxStage = currentStage == #sharedConfig.plants[currentSort].stages
        if isMaxStage then
            -- 10% chance to consume water/fertilizer when fully grown (10x reduction!)
            if math.random(1, 10) ~= 1 then
                foodLoss = 0
                waterLoss = 0
            end
        end
    end

    local newFood = plant.food - foodLoss
    local newWater = currentWater - waterLoss
    if newFood < 0 then newFood = 0 end
    if newWater < 0 then newWater = 0 end

    -- Pest infestation check
    local currentPests = plant.pests
    if not currentPests or currentPests == "" then
        -- 5% base chance, modified by immunity
        local pestChance = math.floor(5 / (genData.immunity or 1.0))
        if pestChance < 1 then pestChance = 1 end
        if (plant.stage and plant.stage > 1) and math.random(1, 100) <= pestChance then
            currentPests = math.random(1, 2) == 1 and 'milben' or 'schimmel'
            MySQL.update.await('UPDATE weed_plants SET pests = ? WHERE id = ?', { currentPests, plant.id })
        end
    end

    local newHealth = plant.health
    if currentPests and currentPests ~= "" and currentPests ~= "protected" then
        -- Pests inflict heavy health damage (5 per check)
        newHealth = newHealth - 5
    else
        if newFood < 50 or newWater < 50 then
            newHealth = newHealth - 1
        else
            newHealth = newHealth + 1
        end
    end

    if newHealth <= 0 then 
        newHealth = 0 
        -- Plant has died, auto-delete it!
        MySQL.prepare.await('DELETE FROM weed_plants WHERE id = ?', { plant.id })
        if plant.property then
            TriggerClientEvent('qbx_weed:client:refreshPropertyPlants', -1, plant.property)
        else
            outsidePlants[plant.id] = nil
            TriggerClientEvent('qbx_weed:client:refreshOutsidePlants', -1, outsidePlants)
        end
        return
    end
    
    if newHealth > 100 then newHealth = 100 end

    MySQL.update.await('UPDATE weed_plants SET food = ?, water = ?, health = ? WHERE id = ?', { newFood, newWater, newHealth, plant.id })
end

---@param plant WeedPlant
local function growPlant(plant)
    if plant.pests and plant.pests ~= "" and plant.pests ~= "protected" then return end
    if plant.health <= 50 then return end

    local grow = math.random(config.randomGrowAmount.min, config.randomGrowAmount.max)
    local citizenId = string.match(plant.property or "", "growhouse_(.+)")
    if citizenId then
        local lab = getLabData(citizenId)
        if lab.power <= 0 then return end -- generator empty: growth stopped
        local lightLvl = lab.upgrades.lighting or 1
        local multiplier = lightLvl == 1 and 1.0 or lightLvl == 2 and 1.5 or 2.2
        grow = math.floor(grow * multiplier)
    end

    -- Apply Genetics Speed
    if plant.genetics then
        local genData = json.decode(plant.genetics)
        if genData and genData.speed then
            grow = math.floor(grow * genData.speed)
        end
    end

    if plant.stageProgress + grow < 100 then
        MySQL.update.await('UPDATE weed_plants SET stageProgress = ? WHERE id = ?', { plant.stageProgress + grow, plant.id })
        return
    end

    if plant.stage == #sharedConfig.plants[plant.sort].stages then return end

    MySQL.update.await('UPDATE weed_plants SET stage = ? WHERE id = ?', { plant.stage + 1, plant.id })
    MySQL.update.await('UPDATE weed_plants SET stageProgress = ? WHERE id = ?', { 0, plant.id })
end

---@param itemSlot integer
---@param seed string
RegisterNetEvent('qbx_weed:server:removeSeed', function(itemSlot, seed)
    local player = exports.qbx_core:GetPlayer(source)
    if not player then return end

    exports.ox_inventory:RemoveItem(player.PlayerData.source, seed, 1, nil, itemSlot)
end)

---@param property? string
---@param seedAmount integer
---@param plantItemName string
---@param plantId integer
---@param plantCoords vector3
RegisterNetEvent('qbx_weed:server:harvestPlant', function(property, _, plantItemName, plantId, plantCoords)
    if (property and sharedConfig.plantsSpawnType == 'outside') or (not property and sharedConfig.plantsSpawnType == 'property') then return end

    local player = exports.qbx_core:GetPlayer(source)
    if not player then return end

    -- Safe property check: treat nil, empty string, and 0 as equivalent
    local playerProperty = player.PlayerData.metadata.currentPropertyId
    if playerProperty == "" or playerProperty == 0 then playerProperty = nil end
    local targetProperty = property
    if targetProperty == "" or targetProperty == 0 then targetProperty = nil end

    if targetProperty and playerProperty ~= targetProperty then return end

    -- Safe coordinate extraction
    local pCoords
    if type(plantCoords) == 'vector3' then
        pCoords = plantCoords
    elseif type(plantCoords) == 'table' and plantCoords.x then
        pCoords = vec3(plantCoords.x, plantCoords.y, plantCoords.z)
    else
        return
    end

    local pedCoords = GetEntityCoords(GetPlayerPed(player.PlayerData.source))
    if #(pedCoords - pCoords) > 10.0 then return end -- Increased check range to 10.0 for safety

    local res = MySQL.prepare.await('SELECT gender, leaves_cut, genetics FROM weed_plants WHERE id = ?', { plantId })
    if not res then
        exports.qbx_core:Notify(player.PlayerData.source, locale('error.this_plant_no_longer_exists'), 'error')
        return
    end
    local gender = res.gender
    local leavesCut = res.leaves_cut
    local genData = res.genetics and json.decode(res.genetics) or { yield = 1.0, speed = 1.0 }

    local hasScissors = exports.ox_inventory:Search(player.PlayerData.source, 'count', 'scissors') or 0
    if hasScissors < 1 then
        exports.qbx_core:Notify(player.PlayerData.source, 'Du brauchst eine Schere, um die Pflanze zu ernten!', 'error')
        return
    end

    if gender == 'male' then
        -- Männliche Pflanzen: Keine Blüten, benötigen keine Tütchen, geben weniger Samen (1-3)
        local seedAmount = math.random(1, 3)
        exports.ox_inventory:AddItem(player.PlayerData.source, plantItemName .. '_seed', seedAmount, { genetics = genData, Ertrag = ("%d%%"):format(math.floor((genData.yield or 1.0) * 100)), Wachstum = ("%d%%"):format(math.floor((genData.speed or 1.0) * 100)), Immunitaet = ("%d%%"):format(math.floor((genData.immunity or 1.0) * 100)), THC = ("%d%%"):format(genData.thc or 10), Durst = ("%d%%"):format(math.floor((genData.thirst or 1.0) * 100)), Generation = genData.gen or 1 })
        exports.qbx_core:Notify(player.PlayerData.source, ('Du hast eine männliche Pflanze geerntet und %d Samen erhalten!'):format(seedAmount), 'success')
    else
        -- Weibliche Pflanzen: Geben Blüten (benötigen Tütchen), 10% Chance auf 1 Samen
        local harvestAmount = math.random(config.randomHarvestAmount.min, config.randomHarvestAmount.max)
        if leavesCut == 1 then
            harvestAmount = math.max(1, math.floor(harvestAmount * 0.5)) -- 50% less yield!
        end
        
        -- Apply Genetics Yield
        harvestAmount = math.max(1, math.floor(harvestAmount * (genData.yield or 1.0)))

        local weedBag = exports.ox_inventory:Search(player.PlayerData.source, 'count', sharedConfig.items.emptyBag)
        if weedBag < harvestAmount then
            exports.qbx_core:Notify(player.PlayerData.source, locale('error.you_dont_have_enough_resealable_bags'), 'error')
            return
        end

        if not exports.ox_inventory:RemoveItem(player.PlayerData.source, sharedConfig.items.emptyBag, harvestAmount) then return end

        if math.random(1, 100) <= 10 then
            local seedAmount = 1
            exports.ox_inventory:AddItem(player.PlayerData.source, plantItemName .. '_seed', seedAmount, { genetics = genData, Ertrag = ("%d%%"):format(math.floor((genData.yield or 1.0) * 100)), Wachstum = ("%d%%"):format(math.floor((genData.speed or 1.0) * 100)), Immunitaet = ("%d%%"):format(math.floor((genData.immunity or 1.0) * 100)), THC = ("%d%%"):format(genData.thc or 10), Durst = ("%d%%"):format(math.floor((genData.thirst or 1.0) * 100)), Generation = genData.gen or 1 })
        end
        exports.ox_inventory:AddItem(player.PlayerData.source, plantItemName, harvestAmount, { THC = ("%d%%"):format(genData.thc or 10) })
        exports.qbx_core:Notify(player.PlayerData.source, locale('text.the_plant_has_been_harvested'), 'success')
    end

    MySQL.prepare.await('DELETE FROM weed_plants WHERE id = ?', { plantId })

    if property then
        TriggerClientEvent('qbx_weed:client:refreshPropertyPlants', -1, property)
    else
        outsidePlants[plantId] = nil
        TriggerClientEvent('qbx_weed:client:refreshOutsidePlants', -1, outsidePlants)
    end
end)

RegisterNetEvent('qbx_weed:server:cutClone', function(property, plantItemName, plantId)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local hasScissors = exports.ox_inventory:Search(player.PlayerData.source, 'count', 'scissors') or 0
    if hasScissors < 1 then
        exports.qbx_core:Notify(player.PlayerData.source, 'Du brauchst eine Schere (oder Skalpell), um einen Steckling zu schneiden!', 'error')
        return
    end

    local res = MySQL.prepare.await('SELECT health, genetics, cloned FROM weed_plants WHERE id = ?', { plantId })
    if not res then return end

    if res.cloned and res.cloned == 1 then
        exports.qbx_core:Notify(player.PlayerData.source, 'Diese Pflanze wurde bereits geklont!', 'error')
        return
    end

    if res.health <= 40 then
        exports.qbx_core:Notify(player.PlayerData.source, 'Die Pflanze ist zu schwach (weniger als 40% Gesundheit), um einen Klon zu überleben!', 'error')
        return
    end

    local genData = res.genetics and json.decode(res.genetics) or { yield = 1.0, speed = 1.0 }
    
    -- Deal damage to plant
    local newHealth = res.health - 30
    MySQL.update.await('UPDATE weed_plants SET health = ?, cloned = 1 WHERE id = ?', { newHealth, plantId })

    -- Give clone
    exports.ox_inventory:AddItem(player.PlayerData.source, plantItemName .. '_seed', 1, { genetics = genData, Ertrag = ("%d%%"):format(math.floor((genData.yield or 1.0) * 100)), Wachstum = ("%d%%"):format(math.floor((genData.speed or 1.0) * 100)) })
    exports.qbx_core:Notify(player.PlayerData.source, 'Du hast erfolgreich einen Steckling geschnitten! Die Genetik wurde kopiert.', 'success')

    if property then
        TriggerClientEvent('qbx_weed:client:refreshPropertyPlants', -1, property)
    else
        TriggerClientEvent('qbx_weed:client:refreshOutsidePlants', -1, outsidePlants)
    end
end)

---@param property string
---@param amount integer
---@param plantName string
---@param plantId integer
RegisterNetEvent('qbx_weed:server:foodPlant', function(property, amount, plantName, plantId)
    if (property and sharedConfig.plantsSpawnType == 'outside') or (not property and sharedConfig.plantsSpawnType == 'property') then return end

    local player = exports.qbx_core:GetPlayer(source)
    if not player then return end

    local plantFood = MySQL.prepare.await('SELECT food FROM weed_plants WHERE id = ?', { plantId })
    exports.qbx_core:Notify(player.PlayerData.source, ('%s | %s %s%% + %s%% (%s%%)'):format(sharedConfig.plants[plantName].label, locale('text.nutrition'), plantFood, amount, plantFood + amount), 'inform')

    local newAmount = plantFood + amount
    if newAmount > 100 then
        MySQL.update.await('UPDATE weed_plants SET food = ? WHERE id = ?', { 100, plantId })
    else
        MySQL.update.await('UPDATE weed_plants SET food = ? WHERE id = ?', { newAmount, plantId })
    end

    exports.ox_inventory:RemoveItem(player.PlayerData.source, sharedConfig.items.nutrition, 1)

    if property then
        TriggerClientEvent('qbx_weed:client:refreshPropertyPlants', -1, property)
    else
        TriggerClientEvent('qbx_weed:client:refreshOutsidePlants', -1, outsidePlants)
    end
end)

AddEventHandler('qbx_core:server:onSetMetaData', function(meta, _, value, source)
    if meta ~= 'currentPropertyId' or value then return end

    TriggerClientEvent('qbx_weed:client:refreshOutsidePlants', source, outsidePlants)
end)

CreateThread(function()
    if sharedConfig.plantsSpawnType == 'property' then return end

    local plants = MySQL.query.await('SELECT * FROM weed_plants WHERE property IS NULL')
    for i = 1, #plants do
        local plant = plants[i]
        plant.coords = json.decode(plant.coords)
        plant.coords = vec3(plant.coords.x, plant.coords.y, plant.coords.z)
        outsidePlants[plant.id] = plant.coords
    end
end)

CreateThread(function()
    Wait(1000)
    local sleep = config.plantFoodCheckInterval * 1000
    while true do
        local plants = MySQL.query.await('SELECT id, food, water, health, stage, sort, property, pests, genetics, cloned FROM weed_plants')
        for i = 1, #plants do
            checkPlantFood(plants[i])
        end

        TriggerClientEvent('qbx_weed:client:refreshPlantStats', -1)

        Wait(sleep)
    end
end)

CreateThread(function()
    Wait(1000)
    local sleep = config.plantGrowInterval * 1000
    while true do
        local plants = MySQL.query.await('SELECT id, stage, sort, health, stageProgress, property, pests, genetics FROM weed_plants')
        for i = 1, #plants do
            growPlant(plants[i])
        end

        TriggerClientEvent('qbx_weed:client:refreshPlantStats', -1)

        Wait(sleep)
    end
end)





RegisterNetEvent('qbx_weed:server:carePlant', function(property, amount, careType, plantId)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local columnName = careType == 'water' and 'water' or 'food'
    local currentValue = MySQL.prepare.await(('SELECT %s FROM weed_plants WHERE id = ?'):format(columnName), { plantId })
    if not currentValue then return end

    local newValue = currentValue + amount
    if newValue > 100 then newValue = 100 end

    MySQL.update.await(('UPDATE weed_plants SET %s = ? WHERE id = ?'):format(columnName), { newValue, plantId })

    if property then
        TriggerClientEvent('qbx_weed:client:refreshPropertyPlants', -1, property)
    else
        TriggerClientEvent('qbx_weed:client:refreshOutsidePlants', -1, outsidePlants)
    end
end)

RegisterNetEvent('qbx_weed:server:curePlant', function(property, plantId)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local hasSpray = exports.ox_inventory:Search(player.PlayerData.source, 'count', 'weed_spray') or 0
    if hasSpray < 1 then
        exports.qbx_core:Notify(player.PlayerData.source, 'Du hast kein Pflanzenschutzmittel dabei!', 'error')
        return
    end

    local currentPests = MySQL.prepare.await('SELECT pests FROM weed_plants WHERE id = ?', { plantId })
    
    if currentPests == "protected" then
        exports.qbx_core:Notify(player.PlayerData.source, 'Diese Pflanze ist bereits geschützt!', 'error')
        return
    end

    if currentPests and currentPests ~= "" and currentPests ~= "protected" then
        exports.qbx_core:Notify(player.PlayerData.source, 'Die Pflanze ist bereits befallen! Pflanzenschutzmittel wirkt nicht mehr. Du musst befallene Blätter abschneiden!', 'error')
        return
    end

    if exports.ox_inventory:RemoveItem(player.PlayerData.source, 'weed_spray', 1) then
        MySQL.update.await('UPDATE weed_plants SET pests = "protected" WHERE id = ?', { plantId })
        exports.qbx_core:Notify(player.PlayerData.source, 'Pflanze erfolgreich mit Pflanzenschutzmittel geschützt!', 'success')
        
        if property then
            TriggerClientEvent('qbx_weed:client:refreshPropertyPlants', -1, property)
        else
            TriggerClientEvent('qbx_weed:client:refreshOutsidePlants', -1, outsidePlants)
        end
    end
end)

lib.callback.register('qbx_weed:server:getSeeds', function(source)
    local player = exports.qbx_core:GetPlayer(source)
    if not player then return {} end

    local seeds = {}
    local inventory = exports.ox_inventory:GetInventory(player.PlayerData.source)
    for _, item in pairs(inventory.items) do
        if item.name:match('_seed$') then
            local gen = item.metadata and item.metadata.genetics or { yield = 0.5, speed = 0.5, immunity = 0.5, thc = 10, thirst = 1.0, gen = 1 }
            local immunity = gen.immunity or (item.metadata and item.metadata.immunity) or 0.5
            table.insert(seeds, {
                slot = item.slot,
                name = item.name,
                label = item.label,
                count = item.count,
                yield = gen.yield or 0.5,
                speed = gen.speed or 0.5,
                immunity = immunity,
                thc = gen.thc or 10,
                thirst = gen.thirst or 1.0,
                gen = gen.gen or 1
            })
        end
    end
    return seeds
end)

RegisterNetEvent('qbx_weed:server:crossbreedSeeds', function(slotA, slotB, focus)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local itemA = exports.ox_inventory:GetSlot(src, slotA)
    local itemB = exports.ox_inventory:GetSlot(src, slotB)

    if not itemA or not itemB or not itemA.name:match('_seed$') or not itemB.name:match('_seed$') then
        exports.qbx_core:Notify(src, 'Ungültige Samen ausgewählt!', 'error')
        return
    end

    if itemA.count < 1 or itemB.count < 1 then
        return
    end

    local cost = 500
    if player.Functions.GetMoney('cash') < cost then
        exports.qbx_core:Notify(src, 'Du hast nicht genug Bargeld dabei (500 € benötigt)!', 'error')
        return
    end

    -- Take items and money
    player.Functions.RemoveMoney('cash', cost, "crossbreed-fee")
    exports.ox_inventory:RemoveItem(src, itemA.name, 1, nil, slotA)
    exports.ox_inventory:RemoveItem(src, itemB.name, 1, nil, slotB)

    local genA = itemA.metadata and itemA.metadata.genetics or { yield = math.random(40,90)/100.0, speed = math.random(40,90)/100.0, immunity = math.random(40,90)/100.0, thc = math.random(5,15), thirst = 1.0, gen = 1 }
    local genB = itemB.metadata and itemB.metadata.genetics or { yield = math.random(40,90)/100.0, speed = math.random(40,90)/100.0, immunity = math.random(40,90)/100.0, thc = math.random(5,15), thirst = 1.0, gen = 1 }

    -- Ensure all exist for older seeds
    genA.immunity = genA.immunity or (itemA.metadata and itemA.metadata.immunity or math.random(40,90)/100.0)
    genA.thc = genA.thc or math.random(5,15)
    genA.thirst = genA.thirst or 1.0
    genA.gen = genA.gen or 1

    genB.immunity = genB.immunity or (itemB.metadata and itemB.metadata.immunity or math.random(40,90)/100.0)
    genB.thc = genB.thc or math.random(5,15)
    genB.thirst = genB.thirst or 1.0
    genB.gen = genB.gen or 1

    local isPure = itemA.name == itemB.name
    local resultItemName = isPure and itemA.name or (math.random(1, 2) == 1 and itemA.name or itemB.name)
    local newGen = math.max(genA.gen, genB.gen) + 1

    -- Averages
    local avgYield = (genA.yield + genB.yield) / 2
    local avgSpeed = (genA.speed + genB.speed) / 2
    local avgImmunity = (genA.immunity + genB.immunity) / 2
    local avgThc = math.floor((genA.thc + genB.thc) / 2)
    local avgThirst = (genA.thirst + genB.thirst) / 2

    local epicChance = isPure and 5 or 15
    local badChance = isPure and 10 or 30

    -- Generation penalty (Overbreeding)
    if newGen > 5 then
        badChance = badChance + 15
    end

    -- Focus modifiers
    if focus == 'yield' then
        avgYield = avgYield + math.random(10, 40) / 100.0
        avgSpeed = avgSpeed - math.random(5, 20) / 100.0
        avgImmunity = avgImmunity - math.random(10, 30) / 100.0
        avgThirst = avgThirst + math.random(10, 30) / 100.0
    elseif focus == 'speed' then
        avgSpeed = avgSpeed + math.random(10, 40) / 100.0
        avgYield = avgYield - math.random(5, 20) / 100.0
        avgImmunity = avgImmunity - math.random(10, 30) / 100.0
    elseif focus == 'immunity' then
        avgImmunity = avgImmunity + math.random(10, 40) / 100.0
        avgYield = avgYield - math.random(5, 20) / 100.0
        avgSpeed = avgSpeed - math.random(5, 20) / 100.0
    elseif focus == 'thc' then
        avgThc = avgThc + math.random(2, 6)
        avgYield = avgYield - math.random(10, 30) / 100.0
        avgImmunity = avgImmunity - math.random(10, 30) / 100.0
    end

    -- Mutation
    local isEpic = false
    local mutationRoll = math.random(1, 100)
    if mutationRoll <= epicChance then
        isEpic = true
        avgYield = avgYield + 0.3
        avgSpeed = avgSpeed + 0.3
        avgImmunity = avgImmunity + 0.3
        avgThc = avgThc + 5
        avgThirst = math.max(0.5, avgThirst - 0.2)
    elseif mutationRoll <= epicChance + badChance then
        avgYield = avgYield - 0.15
        avgSpeed = avgSpeed - 0.15
        avgImmunity = avgImmunity - 0.15
        avgThc = math.max(1, avgThc - 3)
        avgThirst = avgThirst + 0.2
    end

    -- Cap values to prevent breaking the game
    avgYield = math.max(0.1, math.min(3.0, avgYield))
    avgSpeed = math.max(0.1, math.min(2.0, avgSpeed))
    avgImmunity = math.max(0.1, math.min(2.0, avgImmunity))
    avgThc = math.max(1, math.min(35, avgThc))
    avgThirst = math.max(0.1, math.min(3.0, avgThirst))

    local newGenData = { yield = avgYield, speed = avgSpeed, immunity = avgImmunity, thc = avgThc, thirst = avgThirst, gen = newGen }
    
    exports.ox_inventory:AddItem(src, resultItemName, 1, {
        genetics = newGenData,
        Ertrag = ("%d%%"):format(math.floor(avgYield * 100)),
        Wachstum = ("%d%%"):format(math.floor(avgSpeed * 100)),
        Immunitaet = ("%d%%"):format(math.floor(avgImmunity * 100)),
        THC = ("%d%%"):format(avgThc),
        Durst = ("%d%%"):format(math.floor(avgThirst * 100)),
        Generation = newGen
    })

    if isEpic then
        exports.qbx_core:Notify(src, 'EPISCHE MUTATION! Der Samen strahlt vor Kraft!', 'success', 5000)
    else
        exports.qbx_core:Notify(src, 'Samen erfolgreich gekreuzt (Gen ' .. newGen .. ').', 'success')
    end
end)

RegisterNetEvent('qbx_weed:server:cutLeaves', function(property, plantId)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local currentPests = MySQL.prepare.await('SELECT pests FROM weed_plants WHERE id = ?', { plantId })
    if not currentPests or currentPests == "" or currentPests == "protected" then
        exports.qbx_core:Notify(player.PlayerData.source, 'Diese Pflanze hat keine Schädlinge.', 'error')
        return
    end

    -- Cure pests and set leaves_cut = 1
    MySQL.update.await('UPDATE weed_plants SET pests = NULL, leaves_cut = 1 WHERE id = ?', { plantId })
    exports.qbx_core:Notify(player.PlayerData.source, 'Befallene Blätter erfolgreich abgeschnitten! Die Pflanze ist geheilt, aber der Ertrag wird gemindert.', 'success')

    if property then
        TriggerClientEvent('qbx_weed:client:refreshPropertyPlants', -1, property)
    else
        TriggerClientEvent('qbx_weed:client:refreshOutsidePlants', -1, outsidePlants)
    end
end)

RegisterNetEvent('qbx_weed:server:consumeWaterItem', function()
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end
    exports.ox_inventory:RemoveItem(src, 'water', 1)
end)

RegisterNetEvent('qbx_weed:server:consumeNutritionItem', function()
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end
    exports.ox_inventory:RemoveItem(src, sharedConfig.items.nutrition, 1)
end)

RegisterNetEvent('qbx_weed:server:testDisease', function(property, plantId)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local pestType = math.random(1, 2) == 1 and 'milben' or 'schimmel'
    MySQL.update.await('UPDATE weed_plants SET pests = ? WHERE id = ?', { pestType, plantId })
    exports.qbx_core:Notify(player.PlayerData.source, 'Test-Krankheit (' .. pestType .. ') ausgelöst!', 'success')

    if property then
        TriggerClientEvent('qbx_weed:client:refreshPropertyPlants', -1, property)
    else
        TriggerClientEvent('qbx_weed:client:refreshOutsidePlants', -1, outsidePlants)
    end
end)

RegisterNetEvent('qbx_weed:server:requestOutsidePlants', function()
    local src = source
    TriggerClientEvent('qbx_weed:client:refreshOutsidePlants', src, outsidePlants)
end)

RegisterNetEvent('qbx_weed:server:speedUpGrowth', function(property, plantId)
    local res = MySQL.prepare.await('SELECT gender, leaves_cut, genetics FROM weed_plants WHERE id = ?', { plantId })
    if not res then return end

    local harvestAmount = math.random(plantConfig.harvestAmount.min, plantConfig.harvestAmount.max)
    if res.leaves_cut then harvestAmount = harvestAmount - plantConfig.harvestAmount.lossAfterPests end
    
    local genData = res.genetics and json.decode(res.genetics) or { yield = 1.0 }
    harvestAmount = math.floor(harvestAmount * (genData.yield or 1.0))

    if res.gender == 'male' then
        nextStage = maxStages
    end

    MySQL.update.await('UPDATE weed_plants SET stage = ?, stageProgress = 100 WHERE id = ?', { nextStage, plantId })

    if property then
        TriggerClientEvent('qbx_weed:client:refreshPropertyPlants', -1, property)
    else
        TriggerClientEvent('qbx_weed:client:refreshOutsidePlants', -1, outsidePlants)
    end
end)

-- Register weed baggies as usable to convert them to drycannabis for md-drugs crafting
local weedBaggies = {
    'weed_skunk',
    'weed_ogkush',
    'weed_amnesia',
    'weed_ak47',
    'weed_purplehaze',
    'weed_whitewidow'
}

for i = 1, #weedBaggies do
    exports.qbx_core:CreateUseableItem(weedBaggies[i], function(source)
        local src = source
        TriggerClientEvent('qbx_weed:client:openBaggie', src, weedBaggies[i])
    end)
end

RegisterNetEvent('qbx_weed:server:openBaggie', function(bagName)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    if exports.ox_inventory:RemoveItem(src, bagName, 1) then
        exports.ox_inventory:AddItem(src, 'drycannabis', 2)
        exports.qbx_core:Notify(src, 'Du hast das Tütchen geöffnet und 2g trockenes Cannabis erhalten.', 'success')
    end
end)

RegisterNetEvent('qbx_weed:server:enterGrowHouse', function()
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local hasKey = exports.ox_inventory:Search(src, 'count', 'weed_lab_key') or 0
    if hasKey < 1 then
        exports.qbx_core:Notify(src, 'Du hast keinen Grow-House Schlüssel!', 'error')
        return
    end

    local citizenId = player.PlayerData.citizenid
    local labId = 'growhouse_' .. citizenId

    -- Calculate unique routing bucket
    local bucketId = 0
    for i = 1, #citizenId do
        bucketId = bucketId + string.byte(citizenId, i)
    end
    bucketId = (bucketId % 60000) + 1000

    SetPlayerRoutingBucket(src, bucketId)
    player.Functions.SetMetaData('currentPropertyId', labId)

    local ped = GetPlayerPed(src)
    SetEntityCoords(ped, 1066.31, -3183.36, -39.16, false, false, false, false)
    SetEntityHeading(ped, 90.0)

    TriggerClientEvent('qbx_weed:client:enteredGrowHouse', src)
    exports.qbx_core:Notify(src, 'Du hast dein privates Grow-House betreten.', 'success')
end)

RegisterNetEvent('qbx_weed:server:leaveGrowHouse', function()
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    SetPlayerRoutingBucket(src, 0)
    player.Functions.SetMetaData('currentPropertyId', nil)

    local ped = GetPlayerPed(src)
    SetEntityCoords(ped, 1013.9, -1571.1, 32.5, false, false, false, false)
    SetEntityHeading(ped, 270.0)

    TriggerClientEvent('qbx_weed:client:leftGrowHouse', src)
    exports.qbx_core:Notify(src, 'Du hast dein Grow-House verlassen.', 'success')
end)

lib.callback.register('qbx_weed:server:getGrowHouseStats', function(source)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return nil end

    local citizenId = player.PlayerData.citizenid
    local lab = getLabData(citizenId)
    return lab
end)

RegisterNetEvent('qbx_weed:server:refillWater', function()
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local cost = 500
    if player.Functions.GetMoney('cash') >= cost then
        player.Functions.RemoveMoney('cash', cost, "growhouse-refill-water")
        local citizenId = player.PlayerData.citizenid
        local lab = getLabData(citizenId)
        lab.water = 100
        MySQL.update.await('UPDATE weed_labs SET water = 100 WHERE citizenid = ?', { citizenId })
        TriggerClientEvent('qbx_weed:client:updateLabStats', src, lab)
        exports.qbx_core:Notify(src, 'Wassertank für 500 € voll aufgefüllt!', 'success')
    else
        exports.qbx_core:Notify(src, 'Du hast nicht genug Bargeld dabei (500 € benötigt)!', 'error')
    end
end)

RegisterNetEvent('qbx_weed:server:refillPower', function()
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local cost = 800
    if player.Functions.GetMoney('cash') >= cost then
        player.Functions.RemoveMoney('cash', cost, "growhouse-refill-power")
        local citizenId = player.PlayerData.citizenid
        local lab = getLabData(citizenId)
        lab.power = 100
        MySQL.update.await('UPDATE weed_labs SET power = 100 WHERE citizenid = ?', { citizenId })
        TriggerClientEvent('qbx_weed:client:updateLabStats', src, lab)
        exports.qbx_core:Notify(src, 'Generator für 800 € voll betankt!', 'success')
    else
        exports.qbx_core:Notify(src, 'Du hast nicht genug Bargeld dabei (800 € benötigt)!', 'error')
    end
end)

RegisterNetEvent('qbx_weed:server:buyUpgrade', function(data)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local citizenId = player.PlayerData.citizenid
    local lab = getLabData(citizenId)
    local upgradeType = data.type

    local currentLvl = lab.upgrades[upgradeType] or 1
    if currentLvl >= 3 then
        return exports.qbx_core:Notify(src, 'Dieses Upgrade ist bereits auf dem maximalen Level!', 'error')
    end

    local cost = 0
    if upgradeType == 'lighting' then
        cost = currentLvl == 1 and 15000 or 35000
    elseif upgradeType == 'ventilation' then
        cost = currentLvl == 1 and 12000 or 25000
    elseif upgradeType == 'watering' then
        cost = currentLvl == 1 and 10000 or 30000
    else
        return
    end

    if player.Functions.GetMoney('cash') >= cost then
        player.Functions.RemoveMoney('cash', cost, "growhouse-upgrade-" .. upgradeType)
        lab.upgrades[upgradeType] = currentLvl + 1
        MySQL.update.await('UPDATE weed_labs SET upgrades = ? WHERE citizenid = ?', { json.encode(lab.upgrades), citizenId })
        TriggerClientEvent('qbx_weed:client:updateLabStats', src, lab)
        exports.qbx_core:Notify(src, ('Erfolgreich Upgrade gekauft für %d €!'):format(cost), 'success')
    else
        exports.qbx_core:Notify(src, ('Du hast nicht genug Bargeld dabei (%d € benötigt)!'):format(cost), 'error')
    end
end)

-- Periodic consumption thread
CreateThread(function()
    while true do
        Wait(60000) -- consume resources every 60 seconds
        for citizenId, lab in pairs(cachedLabs) do
            local lightLvl = lab.upgrades.lighting or 1
            local ventLvl = lab.upgrades.ventilation or 1
            local powerLoss = 0.5 * lightLvl + 0.3 * ventLvl
            
            lab.power = math.max(0, lab.power - powerLoss)
            
            MySQL.update.await('UPDATE weed_labs SET upgrades = ?, water = ?, power = ? WHERE citizenid = ?', {
                json.encode(lab.upgrades), math.floor(lab.water), math.floor(lab.power), citizenId
            })
        end
    end
end)

-- Intercept new seed item creation to inject baseline genetics
CreateThread(function()
    exports.ox_inventory:registerHook('createItem', function(payload)
        -- Check if it's a seed and has no genetics metadata yet
        if payload.item.name:match('_seed$') and (not payload.metadata or not payload.metadata.genetics) then
            local genData = {
                yield = math.random(40, 90) / 100.0,
                speed = math.random(40, 90) / 100.0,
                immunity = math.random(40, 90) / 100.0,
                thc = math.random(5, 15),
                thirst = 1.0,
                gen = 1
            }
            return {
                genetics = genData,
                Ertrag = ("%d%%"):format(math.floor(genData.yield * 100)),
                Wachstum = ("%d%%"):format(math.floor(genData.speed * 100)),
                Immunitaet = ("%d%%"):format(math.floor(genData.immunity * 100)),
                THC = ("%d%%"):format(genData.thc),
                Durst = ("%d%%"):format(math.floor(genData.thirst * 100)),
                Generation = genData.gen
            }
        end
    end, {
        print = false,
        itemFilter = {
            ak47_seed = true,
            skunk_seed = true,
            amnesia_seed = true,
            widow_seed = true,
            ogkush_seed = true,
            purple_seed = true
        }
    })
end)
