local config = require 'config.server'
local sharedConfig = require 'config.shared'
local cooldowns = {}

---@param src number Player server ID
---@param action string The action type (pick, stomp, press, bottle)
---@param limit integer Cooldown time in seconds
---@return boolean onCooldown True if player is on cooldown
local function onCooldown(src, action, limit)
    local time = os.time()
    if not cooldowns[src] then
        cooldowns[src] = {}
    end
    if cooldowns[src][action] and time - cooldowns[src][action] < limit then
        return true
    end
    cooldowns[src][action] = time
    return false
end

-- Cleanup player cooldowns on disconnect
AddEventHandler('playerDropped', function()
    local src = source
    cooldowns[src] = nil
end)

-- -----------------
-- Callbacks (Check if players have the required items before starting animations)
-- -----------------

lib.callback.register('qbx_vineyard:server:hasGrapes', function(source)
    local src = source
    local count = exports.ox_inventory:GetItem(src, 'grape', nil, true)
    return count >= sharedConfig.grapesNeededForMash
end)

lib.callback.register('qbx_vineyard:server:hasMash', function(source)
    local src = source
    local mash = exports.ox_inventory:GetItem(src, 'grape_mash', nil, true)
    local bottle = exports.ox_inventory:GetItem(src, 'bottle', nil, true)
    return (mash >= sharedConfig.mashNeededForJuice and bottle >= sharedConfig.bottlesNeededForJuice)
end)

lib.callback.register('qbx_vineyard:server:hasWineIngredients', function(source)
    local src = source
    local juice = exports.ox_inventory:GetItem(src, 'grapejuice', nil, true)
    local bottle = exports.ox_inventory:GetItem(src, 'bottle', nil, true)
    return (juice >= sharedConfig.juiceNeededForWine and bottle >= sharedConfig.bottlesNeededForWine)
end)

lib.callback.register('qbx_vineyard:server:hasPremiumWineIngredients', function(source)
    local src = source
    local juice = exports.ox_inventory:GetItem(src, 'grapejuice', nil, true)
    local gold = exports.ox_inventory:GetItem(src, 'goldtraube', nil, true)
    local bottle = exports.ox_inventory:GetItem(src, 'bottle', nil, true)
    return (juice >= sharedConfig.juiceNeededForPremiumWine and gold >= sharedConfig.goldGrapesNeeded and bottle >= sharedConfig.bottlesNeededForPremiumWine)
end)

-- -----------------
-- Net Events (Manufacturing actions: verify ingredients, remove inputs, add yields)
-- -----------------

-- Stage 1: Harvesting Grapes
RegisterNetEvent('qbx_vineyard:server:getGrapes', function(success)
    local src = source
    if onCooldown(src, 'pick', config.cooldowns.pick) then 
        exports.qbx_core:Notify(src, locale('error.cooldown'), 'error')
        return 
    end

    local amt = success and math.random(config.grapeAmount.min, config.grapeAmount.max) or math.random(config.grapeAmountFail.min, config.grapeAmountFail.max)
    
    if exports.ox_inventory:CanCarryItem(src, 'grape', amt) then
        exports.ox_inventory:AddItem(src, "grape", amt)
        print(("[qbx_vineyard] Player %s harvested %s grapes."):format(src, amt))
        
        -- Chance of finding a golden grape
        if success then
            local roll = math.random(1, 100)
            if roll <= sharedConfig.goldGrapeChance then
                if exports.ox_inventory:CanCarryItem(src, 'goldtraube', 1) then
                    exports.ox_inventory:AddItem(src, "goldtraube", 1)
                    exports.qbx_core:Notify(src, locale('task.found_golden_grape'), 'success')
                    print(("[qbx_vineyard] Player %s found a golden grape!"):format(src))
                else
                    print(("[qbx_vineyard] Player %s found a golden grape but is too heavy to carry it."):format(src))
                end
            end
        end
    else
        exports.qbx_core:Notify(src, "Dein Inventar ist zu voll!", 'error')
    end
end)

-- Stage 2: Stomping Grapes in Tub
RegisterNetEvent('qbx_vineyard:server:stompGrapes', function()
    local src = source
    if onCooldown(src, 'stomp', config.cooldowns.stomp) then
        exports.qbx_core:Notify(src, locale('error.cooldown'), 'error')
        return
    end

    local grapes = exports.ox_inventory:GetItem(src, 'grape', nil, true)
    if grapes < sharedConfig.grapesNeededForMash then
        print(("[qbx_vineyard] Player %s failed stomp: lacks grapes (%s/%s)"):format(src, grapes, sharedConfig.grapesNeededForMash))
        exports.qbx_core:Notify(src, locale('error.invalid_items'), 'error')
        return
    end

    if exports.ox_inventory:CanCarryItem(src, 'grape_mash', 1) then
        exports.ox_inventory:RemoveItem(src, 'grape', sharedConfig.grapesNeededForMash)
        exports.ox_inventory:AddItem(src, 'grape_mash', 1)
        print(("[qbx_vineyard] Player %s stomped grapes into mash."):format(src))
    else
        exports.qbx_core:Notify(src, "Dein Inventar ist zu voll!", 'error')
    end
end)

-- Stage 3: Pressing Mash to Juice
RegisterNetEvent('qbx_vineyard:server:pressMash', function(perfect)
    local src = source
    if onCooldown(src, 'press', config.cooldowns.press) then
        exports.qbx_core:Notify(src, locale('error.cooldown'), 'error')
        return
    end

    local mash = exports.ox_inventory:GetItem(src, 'grape_mash', nil, true)
    local bottle = exports.ox_inventory:GetItem(src, 'bottle', nil, true)
    if mash < sharedConfig.mashNeededForJuice or bottle < sharedConfig.bottlesNeededForJuice then
        print(("[qbx_vineyard] Player %s failed press: Mash (%s/%s), Bottles (%s/%s)"):format(
            src, mash, sharedConfig.mashNeededForJuice, bottle, sharedConfig.bottlesNeededForJuice
        ))
        exports.qbx_core:Notify(src, locale('error.invalid_items'), 'error')
        return
    end

    local yieldConfig = perfect and config.juiceYield.success or config.juiceYield.fail
    local amt = math.random(yieldConfig.min, yieldConfig.max)

    if exports.ox_inventory:CanCarryItem(src, 'grapejuice', amt) then
        exports.ox_inventory:RemoveItem(src, 'grape_mash', sharedConfig.mashNeededForJuice)
        exports.ox_inventory:RemoveItem(src, 'bottle', sharedConfig.bottlesNeededForJuice)
        exports.ox_inventory:AddItem(src, 'grapejuice', amt)
        print(("[qbx_vineyard] Player %s pressed mash into %s grapejuice."):format(src, amt))
    else
        exports.qbx_core:Notify(src, "Dein Inventar ist zu voll!", 'error')
    end
end)

-- Stage 4a: Brewing Normal Wine
RegisterNetEvent('qbx_vineyard:server:receiveWine', function(perfect)
    local src = source
    if onCooldown(src, 'bottle', config.cooldowns.bottle) then
        exports.qbx_core:Notify(src, locale('error.cooldown'), 'error')
        return
    end

    local juice = exports.ox_inventory:GetItem(src, 'grapejuice', nil, true)
    local bottle = exports.ox_inventory:GetItem(src, 'bottle', nil, true)
    if juice < sharedConfig.juiceNeededForWine or bottle < sharedConfig.bottlesNeededForWine then
        print(("[qbx_vineyard] Player %s failed wine: Juice (%s/%s), Bottles (%s/%s)"):format(
            src, juice, sharedConfig.juiceNeededForWine, bottle, sharedConfig.bottlesNeededForWine
        ))
        exports.qbx_core:Notify(src, locale('error.invalid_items'), 'error')
        return
    end

    local yieldConfig = perfect and config.wineYield.success or config.wineYield.fail
    local amt = math.random(yieldConfig.min, yieldConfig.max)

    if exports.ox_inventory:CanCarryItem(src, 'wine', amt) then
        exports.ox_inventory:RemoveItem(src, 'grapejuice', sharedConfig.juiceNeededForWine)
        exports.ox_inventory:RemoveItem(src, 'bottle', sharedConfig.bottlesNeededForWine)
        local success = exports.ox_inventory:AddItem(src, 'wine', amt)
        print(("[qbx_vineyard] Player %s brewed wine. Amount: %s, Success: %s"):format(src, amt, tostring(success)))
    else
        exports.qbx_core:Notify(src, "Dein Inventar ist zu voll!", 'error')
        print(("[qbx_vineyard] Player %s tried to brew wine but is too heavy (CanCarryItem failed for %s wine)"):format(src, amt))
    end
end)

-- Stage 4b: Brewing Premium Wine (Edelwein)
RegisterNetEvent('qbx_vineyard:server:receivePremiumWine', function(perfect)
    local src = source
    if onCooldown(src, 'bottle', config.cooldowns.bottle) then
        exports.qbx_core:Notify(src, locale('error.cooldown'), 'error')
        return
    end

    local juice = exports.ox_inventory:GetItem(src, 'grapejuice', nil, true)
    local gold = exports.ox_inventory:GetItem(src, 'goldtraube', nil, true)
    local bottle = exports.ox_inventory:GetItem(src, 'bottle', nil, true)
    if juice < sharedConfig.juiceNeededForPremiumWine or gold < sharedConfig.goldGrapesNeeded or bottle < sharedConfig.bottlesNeededForPremiumWine then
        print(("[qbx_vineyard] Player %s failed premium wine: Juice (%s/%s), Gold (%s/%s), Bottles (%s/%s)"):format(
            src, juice, sharedConfig.juiceNeededForPremiumWine, gold, sharedConfig.goldGrapesNeeded, bottle, sharedConfig.bottlesNeededForPremiumWine
        ))
        exports.qbx_core:Notify(src, locale('error.invalid_items'), 'error')
        return
    end

    local yieldConfig = perfect and config.premiumWineYield.success or config.premiumWineYield.fail
    local amt = math.random(yieldConfig.min, yieldConfig.max)

    if exports.ox_inventory:CanCarryItem(src, 'premium_wine', amt) then
        exports.ox_inventory:RemoveItem(src, 'grapejuice', sharedConfig.juiceNeededForPremiumWine)
        exports.ox_inventory:RemoveItem(src, 'goldtraube', sharedConfig.goldGrapesNeeded)
        exports.ox_inventory:RemoveItem(src, 'bottle', sharedConfig.bottlesNeededForPremiumWine)
        local success = exports.ox_inventory:AddItem(src, 'premium_wine', amt)
        print(("[qbx_vineyard] Player %s brewed premium wine. Amount: %s, Success: %s"):format(src, amt, tostring(success)))
    else
        exports.qbx_core:Notify(src, "Dein Inventar ist zu voll!", 'error')
        print(("[qbx_vineyard] Player %s tried to brew premium wine but is too heavy (CanCarryItem failed for %s premium_wine)"):format(src, amt))
    end
end)

-- -----------------
-- Usable Items (Statuseffects + triggers client drink animations/effects)
-- -----------------

exports.qbx_core:CreateUseableItem('grapejuice', function(source, item)
    if exports.ox_inventory:RemoveItem(source, item.name, 1, nil, item.slot) then
        TriggerClientEvent('qbx_vineyard:client:useGrapeJuice', source)
        local thirst = Player(source).state.thirst or 0
        Player(source).state.thirst = math.min(100, thirst + 25)
    end
end)

exports.qbx_core:CreateUseableItem('wine', function(source, item)
    if exports.ox_inventory:RemoveItem(source, item.name, 1, nil, item.slot) then
        TriggerClientEvent('qbx_vineyard:client:useWine', source)
        
        -- Relieve 20 stress
        local stress = Player(source).state.stress or 0
        Player(source).state:set("stress", math.max(0, stress - 20), true)
        
        local thirst = Player(source).state.thirst or 0
        Player(source).state.thirst = math.min(100, thirst + 15)
        
        local ped = GetPlayerPed(source)
        local currentArmor = GetPedArmour(ped)
        SetPedArmour(ped, math.min(100, currentArmor + 20))
    end
end)

exports.qbx_core:CreateUseableItem('premium_wine', function(source, item)
    if exports.ox_inventory:RemoveItem(source, item.name, 1, nil, item.slot) then
        TriggerClientEvent('qbx_vineyard:client:usePremiumWine', source)
        
        -- Relieve 50 stress
        local stress = Player(source).state.stress or 0
        Player(source).state:set("stress", math.max(0, stress - 50), true)
        
        local thirst = Player(source).state.thirst or 0
        Player(source).state.thirst = math.min(100, thirst + 20)
        
        local ped = GetPlayerPed(source)
        local currentArmor = GetPedArmour(ped)
        SetPedArmour(ped, math.min(100, currentArmor + 50))
        
        local currentHealth = GetEntityHealth(ped)
        local maxHealth = GetEntityMaxHealth(ped)
        SetEntityHealth(ped, math.min(maxHealth, currentHealth + 20))
    end
end)
