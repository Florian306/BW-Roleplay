-- ============================================================================
-- UniCore Banking - Physical Lockers System
-- ============================================================================

Banking.Server = Banking.Server or {}
Banking.Server.Lockers = {}
local ESX = ESX

-- ============================================================================
-- DATABASE MIGRATION
-- ============================================================================

CreateThread(function()
    local success = pcall(function()
        local check = MySQL.query.await("SHOW TABLES LIKE 'bank_lockers'")
        if not check or #check == 0 then
            print('[Banking] Creating `bank_lockers` table...')
            MySQL.query.await([[
                CREATE TABLE IF NOT EXISTS `bank_lockers` (
                    `id` INT(11) NOT NULL AUTO_INCREMENT,
                    `locker_number` VARCHAR(50) DEFAULT NULL,
                    `owner_identifier` VARCHAR(60) DEFAULT NULL,
                    `branch` VARCHAR(50) DEFAULT 'Main',
                    `pin` VARCHAR(4) DEFAULT NULL,
                    `items` LONGTEXT DEFAULT '[]',
                    `rent_paid_until` INT(11) DEFAULT 0,
                    `status` VARCHAR(20) DEFAULT 'active',
                    PRIMARY KEY (`id`),
                    KEY `owner` (`owner_identifier`),
                    KEY `branch` (`branch`)
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
            ]])
            print('[Banking] Lockers table created successfully.')
        end
    end)
    
    if not success then
        print('[Banking] ^1ERROR: Failed to create bank_lockers table.^7')
    end

    -- Register OX Stashes on start
    if Config.Lockers.enabled and Config.Lockers.inventorySystem == 'ox' then
        Banking.Server.RegisterOxStashes()
    end
end)

-- ============================================================================
-- CORE LOGIC
-- ============================================================================

-- Rent a locker
function Banking.Server.RentLocker(source, branch, accountType)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'Player not found' end
    
    if not Config.Lockers.enabled then return false, 'System disabled' end

    -- Check Limit
    if Config.Lockers.limit > 0 then
        local count = MySQL.scalar.await('SELECT COUNT(*) FROM bank_lockers WHERE owner_identifier = ? AND status = ?', { xPlayer.getIdentifier(), 'active' })
        if count >= Config.Lockers.limit then
            return false, 'max_limit_reached'
        end
    end

    -- Check Funds
    local price = Config.Lockers.price
    -- Deduct from bank (or cash if no bank provided, but this is a banking app feature)
    -- Deduct from bank
    local acc = accountType or 'bank'
    if xPlayer.getAccount(acc).money >= price then
        xPlayer.removeAccountMoney(acc, price)
    else
        return false, 'insufficient_funds'
    end

    -- Create Locker
    local lockerNum = 'L-' .. math.random(1000, 9999)
    local expireTime = os.time() + (Config.Lockers.duration * 24 * 60 * 60)

    local id = MySQL.insert.await('INSERT INTO bank_lockers (locker_number, owner_identifier, branch, rent_paid_until, status) VALUES (?, ?, ?, ?, ?)', {
        lockerNum, xPlayer.getIdentifier(), branch or 'Main', expireTime, 'active'
    })

    if id then
        -- Register Stash if OX
        if Config.Lockers.inventorySystem == 'ox' then
            exports.ox_inventory:RegisterStash('uni_locker_'..id, 'Schließfach '..lockerNum, Config.Lockers.oxSettings.slots, Config.Lockers.oxSettings.weight, xPlayer.getIdentifier())
        end
        
        -- Log Transaction
        Banking.Server.LogTransaction({
            from_identifier = xPlayer.getIdentifier(),
            amount = price,
            type = 'locker_rental',
            description = 'Schließfach gemietet: ' .. lockerNum,
            metadata = json.encode({
                locker_id = id,
                locker_number = lockerNum,
                duration_days = Config.Lockers.duration
            })
        })
        
        return true, { id = id, number = lockerNum, expires = expireTime }
    end

    return false, 'db_error'
end

function Banking.Server.RegisterOxStashes()
    local lockers = MySQL.query.await('SELECT id, locker_number, owner_identifier FROM bank_lockers WHERE status = ?', {'active'})
    if lockers then
        for _, locker in ipairs(lockers) do
             exports.ox_inventory:RegisterStash('uni_locker_'..locker.id, 'Schließfach '..locker.locker_number, Config.Lockers.oxSettings.slots, Config.Lockers.oxSettings.weight, locker.owner_identifier)
        end
        print('[Banking] Registered '..#lockers..' OX Stashes for Lockers.')
    end
end

-- Raid Random Locker (for police/robbers without specific target)
function Banking.Server.RaidRandomLocker(source, branch)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'player_not_found' end

    -- Fetch potential targets (active lockers)
    local lockers = MySQL.query.await('SELECT * FROM bank_lockers WHERE status = ? AND branch = ?', {'active', branch or 'Main'})
    
    -- Fallback to all branches if none in specific
    if not lockers or #lockers == 0 then
        lockers = MySQL.query.await('SELECT * FROM bank_lockers WHERE status = ?', {'active'})
    end

    if not lockers or #lockers == 0 then
        return false, 'no_lockers_found'
    end

    -- Pick random
    local target = lockers[math.random(#lockers)]
    
    return true, target
end

-- ============================================================================
-- INTERACTION (OPENING)
-- ============================================================================

RegisterNetEvent('banking:server:openLocker', function(lockerId, inputPin, isRaid)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end

    -- Try to find locker by ID or by locker_number
    local locker
    if tonumber(lockerId) then
        -- It's a numeric ID
        locker = MySQL.single.await('SELECT * FROM bank_lockers WHERE id = ?', {tonumber(lockerId)})
    else
        -- It's a locker_number (e.g., "L-8335")
        locker = MySQL.single.await('SELECT * FROM bank_lockers WHERE locker_number = ?', {lockerId})
    end

    if not locker then
        TriggerClientEvent('ox_lib:notify', source, {type='error', description='Schließfach nicht gefunden'})
        return
    end
    
    -- Check Rent Status
    if locker.rent_paid_until < os.time() and locker.status == 'active' then
        TriggerClientEvent('ox_lib:notify', source, {type='error', description='Miete abgelaufen! Bitte im Banking verlängern.'})
        return
    end

    -- Access Check
    local allowed = false
    
    if isRaid then
        -- Check Raid Permission (Job + Item)
        local jobName = xPlayer.job.name
        if Config.Lockers.raiding.jobs[jobName] then
            allowed = true
            -- Log Raid
            print(string.format('[Banking] LOCKER RAID: %s raided locker %s (Owner: %s)', xPlayer.getName(), locker.locker_number, locker.owner_identifier))
        end
    elseif locker.owner_identifier == xPlayer.getIdentifier() then
        -- Owner has access without PIN
        allowed = true
    elseif locker.pin and inputPin and locker.pin == inputPin then
        -- Correct PIN provided
        allowed = true
    end

    if not allowed then
        TriggerClientEvent('ox_lib:notify', source, {type='error', description='Zugriff verweigert (Falsche PIN?)'})
        return
    end

    -- OPEN INVENTORY
    if Config.Lockers.inventorySystem == 'ox' then
        exports.ox_inventory:forceOpenInventory(source, 'stash', 'uni_locker_'..locker.id)
    else
        -- ESX Legacy Mode (Custom UI / Menu)
        local items = json.decode(locker.items) or {}
        TriggerClientEvent('banking:client:openESXLockerMenu', source, locker.id, items, Config.Lockers.esxSettings)
    end
end)


-- Start Locker Raid (Triggers Alert Immediately)
RegisterNetEvent('banking:server:startLockerRaid', function(branch)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end

    -- [SERVER] Verify job or item before allowing raid
    local jobName  = xPlayer.job.name
    local jobGrade = xPlayer.job.grade_name and xPlayer.job.grade or 0
    local jobCfg   = Config.Lockers.raiding.jobs[jobName]
    local isAllowed = jobCfg ~= nil and jobGrade >= jobCfg

    if not isAllowed then
        -- Item check server-side (ox_inventory)
        if GetResourceState('ox_inventory') == 'started' then
            for _, itemName in ipairs(Config.Lockers.raiding.items or {}) do
                if exports.ox_inventory:GetItem(source, itemName, nil, true) then
                    isAllowed = true
                    break
                end
            end
        else
            -- ESX fallback
            for _, itemName in ipairs(Config.Lockers.raiding.items or {}) do
                local item = xPlayer.getInventoryItem(itemName)
                if item and item.count > 0 then
                    isAllowed = true
                    break
                end
            end
        end
    end

    if not isAllowed then
        TriggerClientEvent('ox_lib:notify', source, {type='error', description='Du hast nicht das nötige Werkzeug!'})
        return
    end

    -- Get player coords for police alert
    local playerCoords = GetEntityCoords(GetPlayerPed(source))

    -- Police Alert (IMMEDIATE)
    if Config.Lockers.raiding.enabled then
        local policeJob = Config.Lockers.raiding.policeJob or 'police'
        local xPlayers = ESX.GetExtendedPlayers('job', policeJob)
        for _, xPolice in pairs(xPlayers) do
            TriggerClientEvent('ox_lib:notify', xPolice.source, {
                title = '🚨 ALARM',
                description = 'Verdächtige Aktivität bei Bankschließfächern!',
                type = 'error',
                icon = 'shield-halved',
                duration = 15000
            })
            TriggerClientEvent('banking:client:policeBlip', xPolice.source, playerCoords)
        end
        print(('[Banking] Police alerted about locker raid at %s'):format(branch or 'Unknown'))
    end
end)

-- Complete Locker Raid (After Minigame Success)
RegisterNetEvent('banking:server:completeLockerRaid', function(branch)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end

    -- [SERVER] Consume raid item for non-police players
    local jobName = xPlayer.job.name
    local jobGrade = xPlayer.job.grade or 0
    local jobCfg  = Config.Lockers.raiding.jobs[jobName]
    local isPolice = jobCfg ~= nil and jobGrade >= jobCfg

    if not isPolice then
        local consumed = false
        if GetResourceState('ox_inventory') == 'started' then
            for _, itemName in ipairs(Config.Lockers.raiding.items or {}) do
                if exports.ox_inventory:GetItem(source, itemName, nil, true) then
                    exports.ox_inventory:RemoveItem(source, itemName, 1)
                    consumed = true
                    break
                end
            end
        else
            for _, itemName in ipairs(Config.Lockers.raiding.items or {}) do
                local item = xPlayer.getInventoryItem(itemName)
                if item and item.count > 0 then
                    xPlayer.removeInventoryItem(itemName, 1)
                    consumed = true
                    break
                end
            end
        end

        if not consumed then
            TriggerClientEvent('ox_lib:notify', source, {type='error', description='Werkzeug fehlt!'})
            return
        end
    end

    local success, targetOrError = Banking.Server.RaidRandomLocker(source, branch)

    if success then
        local locker = targetOrError

        -- Notify Owner
        if Config.Lockers.raiding.notifyOwner then
            local xOwner = ESX.GetPlayerFromIdentifier(locker.owner_identifier)
            if xOwner then
                TriggerClientEvent('ox_lib:notify', xOwner.source, {
                    title = '⚠️ SICHERHEITSWARNUNG',
                    description = 'Dein Schließfach ' .. locker.locker_number .. ' wurde aufgebrochen!',
                    type = 'error',
                    icon = 'triangle-exclamation',
                    duration = 20000
                })
            end
        end

        -- Open Inventory for Raider
        if Config.Lockers.inventorySystem == 'ox' then
            exports.ox_inventory:forceOpenInventory(source, 'stash', 'uni_locker_'..locker.id)
        else
            local items = json.decode(locker.items) or {}
            TriggerClientEvent('banking:client:openESXLockerMenu', source, locker.id, items, Config.Lockers.esxSettings)
        end

        print(('[Banking] Locker %s raided by %s'):format(locker.locker_number, xPlayer.getName()))
    else
        TriggerClientEvent('ox_lib:notify', source, {type='error', description='Keine aktiven Schließfächer gefunden!'})
    end
end)


-- ============================================================================
-- ESX INVENTORY HANDLERS
-- ============================================================================

RegisterNetEvent('banking:server:esxDepositItem', function(lockerId, item, count)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    -- Verify ownership/access again or trust client (if Menu was opened securely)
    -- Better to verify distance at least
    
    local locker = MySQL.single.await('SELECT * FROM bank_lockers WHERE id = ?', {lockerId})
    if not locker then return end

    -- Remove item from player
    local pItem = xPlayer.getInventoryItem(item)
    if pItem.count >= count then
        xPlayer.removeInventoryItem(item, count)
        
        -- Add to DB
        local items = json.decode(locker.items) or {}
        local found = false
        for _, i in ipairs(items) do
            if i.name == item then
                i.count = i.count + count
                found = true
                break
            end
        end
        if not found then
            table.insert(items, {name = item, count = count, label = pItem.label})
        end
        
        MySQL.update.await('UPDATE bank_lockers SET items = ? WHERE id = ?', {json.encode(items), lockerId})
        TriggerClientEvent('banking:client:updateESXLockerMenu', source, items)
    end
end)

RegisterNetEvent('banking:server:esxWithdrawItem', function(lockerId, item, count)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    local locker = MySQL.single.await('SELECT * FROM bank_lockers WHERE id = ?', {lockerId})
    if not locker then return end

    local items = json.decode(locker.items) or {}
    local foundIndex = -1
    
    for k, i in ipairs(items) do
        if i.name == item then
            if i.count >= count then
                i.count = i.count - count
                if i.count <= 0 then foundIndex = k end
                
                if xPlayer.canCarryItem and not xPlayer.canCarryItem(item, count) then
                    TriggerClientEvent('ox_lib:notify', source, {type='error', description='Inventar voll!'})
                    return
                end
                
                xPlayer.addInventoryItem(item, count)
                MySQL.update.await('UPDATE bank_lockers SET items = ? WHERE id = ?', {json.encode(items), lockerId})
                TriggerClientEvent('banking:client:updateESXLockerMenu', source, items)
                return
            end
        end
    end
end)

-- ============================================================================
-- CALLBACKS
-- ============================================================================

ESX.RegisterServerCallback('banking:server:getMyLockers', function(source, cb)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return cb({}) end
    
    local lockers = MySQL.query.await('SELECT * FROM bank_lockers WHERE owner_identifier = ?', {xPlayer.getIdentifier()})
    cb(lockers or {})
end)

ESX.RegisterServerCallback('banking:server:rentLocker', function(source, cb, data)
    local success, msg = Banking.Server.RentLocker(source, data.branch, 'bank')
    cb({success = success, message = msg})
end)

ESX.RegisterServerCallback('banking:server:changeLockerPin', function(source, cb, data)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer or not data.lockerId or not data.pin then 
        return cb({success = false, message = 'invalid_data'}) 
    end

    -- Verify Owner
    local locker = MySQL.single.await('SELECT owner_identifier FROM bank_lockers WHERE id = ?', {data.lockerId})
    if not locker then
        return cb({success = false, message = 'locker_not_found'})
    end

    if locker.owner_identifier ~= xPlayer.getIdentifier() then
        return cb({success = false, message = 'not_owner'})
    end

    -- Update PIN
    MySQL.update.await('UPDATE bank_lockers SET pin = ? WHERE id = ?', {data.pin, data.lockerId})
    cb({success = true})
end)

ESX.RegisterServerCallback('banking:server:extendLocker', function(source, cb, data)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer or not data.lockerId then 
        return cb({success = false, message = 'invalid_data'}) 
    end

    -- Verify Owner
    local locker = MySQL.single.await('SELECT * FROM bank_lockers WHERE id = ?', {data.lockerId})
    if not locker then
        return cb({success = false, message = 'locker_not_found'})
    end

    if locker.owner_identifier ~= xPlayer.getIdentifier() then
        return cb({success = false, message = 'not_owner'})
    end

    -- Check Funds
    local price = Config.Lockers.price
    if xPlayer.getAccount('bank').money < price then
        return cb({success = false, message = 'insufficient_funds'})
    end

    -- Deduct Money
    xPlayer.removeAccountMoney('bank', price)

    -- Extend Duration
    local currentExpiry = locker.rent_paid_until
    local newExpiry = currentExpiry + (Config.Lockers.duration * 24 * 60 * 60)
    
    -- Update Database
    MySQL.update.await('UPDATE bank_lockers SET rent_paid_until = ? WHERE id = ?', {newExpiry, data.lockerId})
    
    cb({success = true, newExpiry = newExpiry})
end)

ESX.RegisterServerCallback('banking:server:cancelLocker', function(source, cb, data)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer or not data.lockerId then 
        return cb({success = false, message = 'invalid_data'}) 
    end

    -- Verify Owner
    local locker = MySQL.single.await('SELECT * FROM bank_lockers WHERE id = ?', {data.lockerId})
    if not locker then
        return cb({success = false, message = 'locker_not_found'})
    end

    if locker.owner_identifier ~= xPlayer.getIdentifier() then
        return cb({success = false, message = 'not_owner'})
    end

    -- Check if locker is empty (ox_inventory only)
    if Config.Lockers.inventorySystem == 'ox' then
        local stashId = 'uni_locker_'..locker.id
        local items = exports.ox_inventory:GetInventoryItems(stashId)
        
        if items and #items > 0 then
            return cb({success = false, message = 'locker_not_empty'})
        end
    else
        -- ESX JSON mode
        local items = json.decode(locker.items) or {}
        if #items > 0 then
            return cb({success = false, message = 'locker_not_empty'})
        end
    end

    -- Calculate Refund (remaining days)
    local now = os.time()
    local remainingTime = locker.rent_paid_until - now
    
    if remainingTime > 0 then
        local remainingDays = math.floor(remainingTime / (24 * 60 * 60))
        local totalDays = Config.Lockers.duration
        local refundPercent = remainingDays / totalDays
        local refund = math.floor(Config.Lockers.price * refundPercent)
        
        -- Give refund
        if refund > 0 then
            xPlayer.addAccountMoney('bank', refund)
        end
        
        -- Delete Locker
        MySQL.update.await('DELETE FROM bank_lockers WHERE id = ?', {data.lockerId})
        
        -- Log Transaction
        Banking.Server.LogTransaction({
            to_identifier = xPlayer.getIdentifier(),
            amount = refund,
            type = 'locker_cancellation',
            description = 'Schließfach gekündigt: ' .. locker.locker_number .. ' (Rückerstattung)',
            metadata = json.encode({
                locker_id = data.lockerId,
                locker_number = locker.locker_number,
                remaining_days = remainingDays,
                refund_amount = refund
            })
        })
        
        cb({success = true, refund = refund, remainingDays = remainingDays})
    else
        -- Expired, no refund
        MySQL.update.await('DELETE FROM bank_lockers WHERE id = ?', {data.lockerId})
        
        -- Log Transaction (no refund)
        Banking.Server.LogTransaction({
            from_identifier = xPlayer.getIdentifier(),
            amount = 0,
            type = 'locker_cancellation',
            description = 'Schließfach gekündigt: ' .. locker.locker_number .. ' (abgelaufen)',
            metadata = json.encode({
                locker_id = data.lockerId,
                locker_number = locker.locker_number,
                remaining_days = 0,
                refund_amount = 0
            })
        })
        
        cb({success = true, refund = 0, remainingDays = 0})
    end
end)

