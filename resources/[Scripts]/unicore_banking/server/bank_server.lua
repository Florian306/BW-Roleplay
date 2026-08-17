-- ============================================================================
-- UniCore Banking - Bank Server Status System (SERVER)
-- ============================================================================

Banking.Server.Status = {
    online = true,
    reason = nil,
    downSince = nil,
    estimatedUptime = nil,
    autoRestoreTimer = nil,
    lastHack = 0,
    nextRandomEvent = 0
}

Banking.Server.ActiveHacks = {}

-- ============================================================================
-- CORE FUNCTIONS
-- ============================================================================

---Set Bank Server Status
---@param online boolean
---@param reason string|nil
---@param duration number|nil Duration in minutes
function Banking.Server.SetServerStatus(online, reason, duration)
    Banking.Server.Status.online = online
    Banking.Server.Status.reason = reason
    Banking.Server.Status.downSince = online and nil or os.time()
    Banking.Server.Status.estimatedUptime = duration and (os.time() + (duration * 60)) or nil

    -- Clear existing timer
    if Banking.Server.Status.autoRestoreTimer then
        ClearTimeout(Banking.Server.Status.autoRestoreTimer)
        Banking.Server.Status.autoRestoreTimer = nil
    end

    -- Broadcast to all clients
    TriggerClientEvent('banking:client:serverStatusUpdate', -1, Banking.Server.Status)

    -- Update news ticker
    if not online and reason then
        local reasonConfig = Config.BankServer.Reasons[reason]
        if reasonConfig then
            local ticker = reasonConfig.ticker
            if duration then
                ticker = ticker:gsub('{duration}', tostring(duration))
            end

            TriggerClientEvent('banking:client:updateNews', -1, {
                headline = ticker,
                type = 'server_' .. reason,
                expiresAt = Banking.Server.Status.estimatedUptime or 9999999999
            })
        end
    else
        -- Clear ticker when online
        TriggerClientEvent('banking:client:updateNews', -1, nil)
    end

    -- Auto-restore if configured
    if not online and duration and reasonConfig and reasonConfig.autoRestore then
        Banking.Server.Status.autoRestoreTimer = SetTimeout(duration * 60000, function()
            Banking.Server.SetServerStatus(true, nil, nil)

            -- Notify all players
            TriggerClientEvent('banking:client:showBigNotification', -1, {
                title = L('bank_server_restored'),
                description = L('bank_server_back_online'),
                icon = '✅',
                color = '#10B981',
                duration = 8000
            })

            Banking.Debug('[BankServer] Auto-restored after ' .. tostring(duration) .. ' minutes')
        end)
    end

    Banking.Debug(('[BankServer] Status changed: %s | Reason: %s | Duration: %s min'):format(
        online and 'ONLINE' or 'OFFLINE',
        reason or 'none',
        duration or 'indefinite'
    ))
end

---Check if server is online
---@return boolean
function Banking.Server.IsServerOnline()
    return Banking.Server.Status.online
end

-- Export
exports('IsServerOnline', Banking.Server.IsServerOnline)

-- ============================================================================
-- RANDOM EVENTS SYSTEM
-- ============================================================================

function Banking.Server.StartRandomEvents()
    if not Config.BankServer.RandomEvents.Enabled then return end

    CreateThread(function()
        while true do
            Wait(60000) -- Check every minute

            local now = os.time()

            -- Check if it's time for a random event
            if now >= Banking.Server.Status.nextRandomEvent and Banking.Server.Status.online then
                -- Try each event type
                for eventType, eventConfig in pairs(Config.BankServer.RandomEvents) do
                    if type(eventConfig) == 'table' and eventConfig.enabled and eventType ~= 'Enabled' then
                        if math.random() <= eventConfig.probability then
                            local duration = math.random(eventConfig.minDuration, eventConfig.maxDuration)
                            local reasonKey = eventType:gsub('(%l)(%u)', '%1_%2'):lower() -- CamelCase to snake_case

                            Banking.Server.SetServerStatus(false, reasonKey, duration)

                            -- Broadcast to all
                            TriggerClientEvent('banking:client:showBigNotification', -1, {
                                title = L('bank_server_offline'),
                                description = L('reason_' .. reasonKey),
                                icon = Config.BankServer.Reasons[reasonKey].icon or '⚠️',
                                color = Config.BankServer.Reasons[reasonKey].color or '#EF4444',
                                duration = 10000
                            })

                            -- Set next event time
                            local nextInterval = math.random(eventConfig.minInterval, eventConfig.maxInterval)
                            Banking.Server.Status.nextRandomEvent = now + (nextInterval * 60)

                            Banking.Debug(('[BankServer] Random event triggered: %s for %d minutes'):format(reasonKey,
                                duration))
                            break
                        end
                    end
                end
            end
        end
    end)
end

-- ============================================================================
-- HACKING SYSTEM
-- ============================================================================

RegisterNetEvent('banking:server:startBankHack', function()
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end

    if not Config.BankServer.Enabled then return end

    if not Config.BankServer.Hacking.enabled then
        return Banking.Notify(source, { type = 'error', description = L('hack_disabled') })
    end

    -- Check cooldown
    local now = os.time()
    if now < Banking.Server.Status.lastHack + (Config.BankServer.Hacking.cooldownMinutes * 60) then
        local remaining = math.ceil((Banking.Server.Status.lastHack + (Config.BankServer.Hacking.cooldownMinutes * 60) - now) /
        60)
        return Banking.Notify(source, { type = 'error', description = L('hack_cooldown', remaining) })
    end

    -- Check if server already offline
    if not Banking.Server.Status.online then
        return Banking.Notify(source, { type = 'error', description = L('server_already_offline') })
    end

    -- Check police count
    if Config.BankServer.Hacking.minPoliceOnline > 0 then
        local policeCount = 0
        local xPlayers = ESX.GetExtendedPlayers()
        for _, player in pairs(xPlayers) do
            if player.job.name == Config.BankServer.Hacking.policeJob then
                policeCount = policeCount + 1
            end
        end

        if policeCount < Config.BankServer.Hacking.minPoliceOnline then
            return Banking.Notify(source,
                { type = 'error', description = L('not_enough_police', Config.BankServer.Hacking.minPoliceOnline) })
        end
    end

    -- Check blacklisted jobs
    if Config.BankServer.Hacking.blacklistedJobs and Config.BankServer.Hacking.blacklistedJobs[xPlayer.job.name] then
        return Banking.Notify(source, { type = 'error', description = L('hack_job_blacklisted') })
    end

    -- Check item (ox_inventory)
    if Config.BankServer.Hacking.requiredItem then
        local hasItem = exports.ox_inventory:Search(source, 'count', Config.BankServer.Hacking.requiredItem)
        if hasItem < 1 then
            return Banking.Notify(source, { type = 'error', description = L('missing_hack_item') })
        end
    end

    -- Check location
    local playerCoords = GetEntityCoords(GetPlayerPed(source))
    local distance = #(playerCoords - Config.BankServer.Hacking.requiredLocation)
    if distance > Config.BankServer.Hacking.locationRadius then
        return Banking.Notify(source, { type = 'error', description = L('wrong_location') })
    end

    -- Start minigame
    Banking.Server.ActiveHacks[source] = {
        startTime = os.time(),
        active = true
    }
    TriggerClientEvent('banking:client:startHackMinigame', source)

    -- Police alert (Immediate with Blip)
    if Config.BankServer.Hacking.policeAlert then
        local xPlayers = ESX.GetExtendedPlayers('job', Config.BankServer.Hacking.policeJob)
        for _, xPlayer in pairs(xPlayers) do
            -- Notification
            TriggerClientEvent('ox_lib:notify', xPlayer.source, {
                title = L('police_alert_title'),
                description = L('police_alert_bank_hack'),
                type = 'error',
                icon = 'shield-halved',
                duration = 15000
            })

            -- Map Blip (Code 10-90)
            TriggerClientEvent('banking:client:policeBlip', xPlayer.source, Config.BankServer.Hacking.requiredLocation)
        end

        if Config.BankServer.Debug then
            print('[BankServer] Police alerted about hack attempt (Immediate)')
        end
    end
end)

RegisterNetEvent('banking:server:hackSuccess', function()
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end

    -- Verify active hack session
    local session = Banking.Server.ActiveHacks[source]
    if not session or not session.active then
        Banking.Warn(('Player %s (%s) triggered hackSuccess without starting a hack session!'):format(xPlayer.getName(), xPlayer.identifier))
        return
    end

    -- Verify duration (transferDuration + latency buffer)
    local transferDurSec = math.floor((Config.BankServer.Hacking.transferDuration or 60000) / 1000)
    local minDuration = math.max(5, transferDurSec - 5)
    local elapsed = os.time() - session.startTime
    if elapsed < minDuration then
        Banking.Warn(('Player %s (%s) triggered hackSuccess too quickly (%d seconds elapsed, expected at least %d)!'):format(xPlayer.getName(), xPlayer.identifier, elapsed, minDuration))
        Banking.Server.ActiveHacks[source] = nil
        return
    end

    -- Verify distance to server room
    local playerCoords = GetEntityCoords(GetPlayerPed(source))
    local distance = #(playerCoords - Config.BankServer.Hacking.requiredLocation)
    if distance > Config.BankServer.Hacking.locationRadius then
        Banking.Warn(('Player %s (%s) triggered hackSuccess too far from the hack location (distance: %.2f)!'):format(xPlayer.getName(), xPlayer.identifier, distance))
        Banking.Server.ActiveHacks[source] = nil
        return
    end

    -- Clear session
    Banking.Server.ActiveHacks[source] = nil

    -- Set server offline
    local duration = math.random(Config.BankServer.Hacking.minDowntime, Config.BankServer.Hacking.maxDowntime)
    Banking.Server.SetServerStatus(false, 'hack', duration)
    Banking.Server.Status.lastHack = os.time()

    -- Give reward
    if Config.BankServer.Hacking.reward.enabled then
        local amount = math.random(Config.BankServer.Hacking.reward.min, Config.BankServer.Hacking.reward.max)

        if Config.BankServer.Hacking.reward.type == 'black_money' then
            if Banking.UseOxInventory then
                exports.ox_inventory:AddItem(source, 'black_money', amount)
            else
                -- Determine account name for black money (ESX legacy usually 'black_money')
                local account = 'black_money'
                xPlayer.addAccountMoney(account, amount)
            end
        else
            if Banking.UseOxInventory then
                exports.ox_inventory:AddItem(source, 'money', amount)
            else
                xPlayer.addMoney(amount)
            end
        end
        Banking.Notify(source, { type = 'success', description = L('hack_reward', amount) })
    end

    -- Remove/Consume item (ox_inventory)
    if Config.BankServer.Hacking.requiredItem and Config.BankServer.Hacking.consumeItem then
        exports.ox_inventory:RemoveItem(source, Config.BankServer.Hacking.requiredItem, 1)
    end

    -- Broadcast to all
    TriggerClientEvent('banking:client:showBigNotification', -1, {
        title = L('bank_server_hacked_title'),
        description = L('bank_server_hacked_desc'),
        icon = '💀',
        color = '#DC2626',
        duration = 15000
    })

    Banking.Debug(('[BankServer] Successful hack by %s (%s)'):format(xPlayer.getName(), xPlayer.identifier))
end)

RegisterNetEvent('banking:server:hackFailed', function()
    local source = source
    Banking.Server.ActiveHacks[source] = nil
    Banking.Notify(source, { type = 'error', description = L('hack_failed') })
end)

AddEventHandler('playerDropped', function(reason)
    local source = source
    if Banking.Server.ActiveHacks[source] then
        Banking.Server.ActiveHacks[source] = nil
    end
end)

---System Restore (Police)
RegisterNetEvent('banking:server:restoreServer', function()
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end

    if not Config.BankServer.Enabled then return end

    -- Check permissions (must match police job)
    if xPlayer.job.name ~= Config.BankServer.Hacking.policeJob then
        return Banking.Notify(source, { type = 'error', description = L('no_permission') })
    end

    -- Restore server
    Banking.Server.SetServerStatus(true, nil, nil)

    -- Notify player
    Banking.Notify(source, { type = 'success', description = L('bank_server_restored_success') })

    -- Broadcast to all
    TriggerClientEvent('banking:client:showBigNotification', -1, {
        title = L('bank_server_restored'),
        description = L('bank_server_back_online'),
        icon = '✅',
        color = '#10B981',
        duration = 8000
    })

    Banking.Debug(('[BankServer] System restored by %s (%s)'):format(xPlayer.getName(), xPlayer.identifier))
end)

-- ============================================================================
-- ADMIN COMMAND
-- ============================================================================

RegisterCommand(Config.Commands.BankServer.name, function(source, args, rawCommand)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer or (Config.Commands.BankServer.adminOnly and xPlayer.getGroup() ~= 'admin') then return end

    if not Config.BankServer.Enabled then
        return Banking.Notify(source, { type = 'error', description = L('bank_server_disabled') })
    end

    local action = args[1]

    if action == 'online' or action == 'restore' then
        Banking.Server.SetServerStatus(true, nil, nil)

        -- Send big notification to all players
        TriggerClientEvent('banking:client:showBigNotification', -1, {
            title = L('bank_server_restored'),
            description = L('bank_server_back_online'),
            icon = '✅',
            color = '#10B981',
            duration = 8000
        })
    elseif action == 'offline' then
        Banking.Server.SetServerStatus(false, nil, nil)
        Banking.Notify(source, { type = 'info', description = L('bank_server_offline_manual') })
    elseif action == 'status' then
        local status = Banking.Server.Status.online and 'ONLINE' or 'OFFLINE'
        local msg = ('Status: %s'):format(status)
        if not Banking.Server.Status.online then
            msg = msg .. (' | Reason: %s'):format(Banking.Server.Status.reason or 'unknown')
            if Banking.Server.Status.estimatedUptime then
                local remaining = math.ceil((Banking.Server.Status.estimatedUptime - os.time()) / 60)
                msg = msg .. (' | Remaining: %d min'):format(remaining)
            end
        end
        Banking.Notify(source, { type = 'info', description = msg })
    else
        -- Specific reason
        local reason = action
        local duration = tonumber(args[2])

        if Config.BankServer.Reasons[reason] then
            if not duration then
                duration = 30 -- Default 30 minutes
            end
            Banking.Server.SetServerStatus(false, reason, duration)

            -- Send big notification to all players
            TriggerClientEvent('banking:client:showBigNotification', -1, {
                title = L('bank_server_offline'),
                description = L('reason_' .. reason),
                icon = Config.BankServer.Reasons[reason].icon or '⚠️',
                color = Config.BankServer.Reasons[reason].color or '#EF4444',
                duration = 10000
            })
        else
            Banking.Notify(source, { type = 'error', description = L('usage_bankserver') })
        end
    end
end, false)

-- ============================================================================
-- INITIALIZATION
-- ============================================================================

CreateThread(function()
    Wait(5000)

    if Config.BankServer.Enabled then
        Banking.Server.StartRandomEvents()

        -- Set initial next event time (1-3 hours from now)
        if Config.BankServer.RandomEvents.Enabled then
            Banking.Server.Status.nextRandomEvent = os.time() + (math.random(60, 180) * 60)
        end

        Banking.Debug('[BankServer] System initialized')
    end
end)
