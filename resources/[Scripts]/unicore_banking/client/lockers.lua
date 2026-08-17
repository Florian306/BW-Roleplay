-- ============================================================================
-- UniCore Banking - Client Lockers System
-- ============================================================================

local ESX = ESX
local isRaiding = false

CreateThread(function()
    if not Config.Lockers or not Config.Lockers.enabled then return end

    for i, location in ipairs(Config.Lockers.locations) do
        -- TARGET OPTION
        local options = {
            {
                name = 'open_locker_'..i,
                icon = 'fas fa-key',
                label = L('open_locker'),
                onSelect = function()
                    OpenLockerDialog(location.branch)
                end
            }
        }

        -- RAID OPTION (Police / Criminals)
        if Config.Lockers.raiding.enabled then
            table.insert(options, {
                name = 'raid_locker_'..i,
                icon = 'fas fa-hammer',
                label = L('raid_locker'),
                canInteract = function()
                    return CanRaidLocker()
                end,
                onSelect = function()
                    RaidLockerDialog(location.branch)
                end
            })
        end

        if location.prop then
            exports.ox_target:addModel(location.prop, options)
        else
            exports.ox_target:addBoxZone({
                coords = location.coords,
                size = vec3(2, 2, 2),
                rotation = 45,
                debug = false,
                options = options
            })
        end
    end
end)

-- ============================================================================
-- INTERACTION LOGIC
-- ============================================================================

function OpenLockerDialog(branch)
    -- Fetch owned lockers to display "Quick Access"
    ESX.TriggerServerCallback('banking:server:getMyLockers', function(lockers)
        local myLockers = {}
        
        -- Filter for this branch if needed, or show all?
        -- System says lockers are branch specific in DB (branch column).
        -- Let's filter client side or server side. Server returns all.
        -- We filter here.
        if lockers then
            for _, l in ipairs(lockers) do
                if l.branch == branch or l.branch == 'Main' then -- loose check
                    table.insert(myLockers, l)
                end
            end
        end

        SetNuiFocus(true, true)
        SendNUIMessage({
            action = 'openLockerAccess',
            data = {
                myLockers = myLockers,
                branch = branch,
                locales = Locales[Config.Locale] or Locales['de']
            }
        })
    end)
end

function CanRaidLocker()
    local playerJob = ESX.GetPlayerData().job

    -- Job check (police/sheriff can always raid)
    local jobConfig = Config.Lockers.raiding.jobs[playerJob.name]
    if jobConfig and playerJob.grade >= jobConfig then
        return true
    end

    -- Item check via ox_inventory
    if GetResourceState('ox_inventory') == 'started' then
        for _, itemName in ipairs(Config.Lockers.raiding.items or {}) do
            if exports.ox_inventory:GetItemCount(itemName) > 0 then
                return true
            end
        end
        return false
    end

    -- Fallback: ESX inventory check
    local playerData = ESX.GetPlayerData()
    if playerData and playerData.inventory then
        for _, itemName in ipairs(Config.Lockers.raiding.items or {}) do
            for _, invItem in ipairs(playerData.inventory) do
                if invItem.name == itemName and invItem.count > 0 then
                    return true
                end
            end
        end
    end

    return false
end

function RaidLockerDialog(branch)
    -- 1. Confirmation
    local confirm = lib.alertDialog({
        header = L('raid_locker'),
        content = 'Willst du versuchen, ein zufälliges Schließfach aufzubohren?',
        centered = true,
        cancel = true
    })

    if confirm ~= 'confirm' then return end

    -- 2. SOFORT Alert Police (BEFORE Minigame!)
    TriggerServerEvent('banking:server:startLockerRaid', branch)
    
    -- 3. Play classic drill sound during raid (Fleeca Heist)
    PlaySoundFrontend(-1, "Drill", "DLC_HEIST_FLEECA_SOUNDSET", true)
    
    -- 4. Drilling Minigame / Progress
    local success = lib.progressBar({
        duration = Config.Lockers.raiding.duration * 1000,
        label = L('raiding_progress'),
        useWhileDead = false,
        canCancel = true,
        disable = {
            car = true,
            move = true
        },
        anim = {
            dict = 'anim@heists@fleeca_bank@drilling',
            clip = 'drill_straight_idle'
        },
        prop = {
            model = `hei_prop_heist_drill`,
            pos = vec3(0.00, 0.00, 0.00),
            rot = vec3(0.00, 0.00, 0.00),
            bone = 28422
        },
    })
    
    -- Stop alarm sound
    StopSound(-1)
    
    if success then
        -- Success
        TriggerServerEvent('banking:server:completeLockerRaid', branch)
    else
        -- Cancelled
        lib.notify({type = 'error', description = L('raid_failed')})
    end
end

-- ============================================================================
-- ESX INVENTORY MENU (FALLBACK)
-- ============================================================================

RegisterNetEvent('banking:client:openESXLockerMenu', function(lockerId, items, settings)
    local elements = {}

    -- WITHDRAW SECTION
    table.insert(elements, {label = '--- ' .. L('withdraw_item') .. ' ---', value = nil})
    for _, item in ipairs(items) do
        table.insert(elements, {
            label = string.format('%s (x%d)', item.label, item.count),
            value = 'withdraw',
            item = item.name,
            count = item.count
        })
    end

    -- DEPOSIT SECTION
    table.insert(elements, {label = '--- ' .. L('deposit_item') .. ' ---', value = nil})
    table.insert(elements, {label = L('deposit_item'), value = 'deposit_action'})

    ESX.UI.Menu.Open('default', GetCurrentResourceName(), 'locker_menu', {
        title = L('lockers'),
        align = 'right',
        elements = elements
    }, function(data, menu)
        local action = data.current.value

        if action == 'withdraw' then
            local input = lib.inputDialog(L('withdraw_item'), {
                {type = 'number', label = L('item_count'), default = 1, max = data.current.count}
            })
            if input and input[1] > 0 then
                TriggerServerEvent('banking:server:esxWithdrawItem', lockerId, data.current.item, input[1])
                menu.close()
            end

        elseif action == 'deposit_action' then
            -- Open Player Inventory Selection
            OpenPlayerInventoryMenu(lockerId)
        end
    end, function(data, menu)
        menu.close()
    end)
end)

function OpenPlayerInventoryMenu(lockerId)
    ESX.TriggerServerCallback('banking:server:getPlayerInventory', function(inventory)
        local elements = {}
        for _, item in ipairs(inventory) do
            if item.count > 0 then
                table.insert(elements, {
                    label = string.format('%s (x%d)', item.label, item.count),
                    value = item.name,
                    count = item.count
                })
            end
        end

        ESX.UI.Menu.Open('default', GetCurrentResourceName(), 'locker_deposit_menu', {
            title = L('deposit_item'),
            align = 'right',
            elements = elements
        }, function(data, menu)
            local input = lib.inputDialog(L('deposit_item'), {
                {type = 'number', label = L('item_count'), default = 1, max = data.current.count}
            })
            if input and input[1] > 0 then
                TriggerServerEvent('banking:server:esxDepositItem', lockerId, data.current.value, input[1])
                menu.close()
                -- Reopen main menu after logic
            end
        end, function(data, menu)
            menu.close()
        end)
    end)
end

-- ============================================================================
-- POLICE ALERT SYSTEM (For Locker Raiding)
-- ============================================================================

RegisterNetEvent('banking:client:playDrillingSound', function()
    local ped = PlayerPedId()
    RequestScriptAudioBank("DLC_HEIST_FLEECA_SOUNDSET", false)
    local soundId = GetSoundId()
    PlaySoundFromEntity(soundId, "Drill", ped, "DLC_HEIST_FLEECA_SOUNDSET", true, 0)
    
    -- Auto-stop after raid duration
    SetTimeout((Config.Lockers.raiding.duration or 30) * 1000, function()
        StopSound(soundId)
        ReleaseSoundId(soundId)
    end)
end)

RegisterNetEvent('banking:client:policeBlip', function(coords)
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, 161) -- Robbery icon
    SetBlipScale(blip, 1.2)
    SetBlipColour(blip, 1) -- Red
    SetBlipAsShortRange(blip, false)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString("🚨 Schließfach-Einbruch")
    EndTextCommandSetBlipName(blip)
    
    -- Flash blip
    SetBlipFlashes(blip, true)
    
    -- Remove after 2 minutes
    SetTimeout(120000, function()
        RemoveBlip(blip)
    end)
end)

