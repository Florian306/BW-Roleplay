-- ============================================================================
-- UniCore Banking - Bank Server Status System (CLIENT)
-- ============================================================================

local serverStatus = {
    online = true,
    reason = nil,
    downSince = nil,
    estimatedUptime = nil
}

-- ============================================================================
-- SERVER STATUS UPDATES
-- ============================================================================

---Update server status from server
RegisterNetEvent('banking:client:serverStatusUpdate', function(status)
    if not Config.BankServer.Enabled then return end
    serverStatus = status
    
    -- If banking is currently open and server went offline, close it
    if not serverStatus.online and IsBankingOpen then
        closeBanking()
        ShowServerOfflineScreen()
    end
    
    if Config.Debug then
        print(('[BankServer] Status updated: %s'):format(serverStatus.online and 'ONLINE' or 'OFFLINE'))
    end
end)

---Show offline screen in NUI
function ShowServerOfflineScreen()
    SetNuiFocus(true, true)  -- Enable mouse cursor
    SendNUIMessage({
        action = 'showServerOffline',
        data = {
            online = serverStatus.online,
            reason = serverStatus.reason,
            downSince = serverStatus.downSince,
            estimatedUptime = serverStatus.estimatedUptime,
            locale = Config.Locale or 'en'
        }
    })
end

---Check if server is online before opening banking
function CanOpenBanking()
    if Config.Debug then
        print('[BankServer Client] Checking if can open banking...')
        print('[BankServer Client] Server online:', serverStatus.online)
    end
    
    -- Always allow if system is disabled
    if not Config.BankServer.Enabled then return true end

    if not serverStatus.online then
        ShowServerOfflineScreen()
        if Config.Debug then
            print('[BankServer Client] Server offline, showing offline screen')
        end
        return false
    end
    return true
end

-- Export for other scripts
exports('CanOpenBanking', CanOpenBanking)
exports('GetServerStatus', function() return serverStatus end)

-- ============================================================================
-- HACKING SYSTEM
-- ============================================================================


---Start Banking Hack Minigame
RegisterNetEvent('banking:client:startHackMinigame', function()
    -- Get enabled stages
    local activeStages = {}
    if Config.BankServer.Hacking.Stages then
        for i, stage in pairs(Config.BankServer.Hacking.Stages) do
            if stage.enabled then
                table.insert(activeStages, stage)
            end
        end
        -- Sort by index (keys in lua table aren't always ordered via pairs)
        table.sort(activeStages, function(a, b) return (a.index or 0) < (b.index or 0) end) 
        -- Actually, since config is [1], [2], pairs might be random, let's use ipairs or direct loop
        activeStages = {}
        for i=1, 10 do -- Limit to 10 stages max check
            if Config.BankServer.Hacking.Stages[i] and Config.BankServer.Hacking.Stages[i].enabled then
                table.insert(activeStages, Config.BankServer.Hacking.Stages[i])
            end
        end
    end
    
    -- Fallback for legacy single provider config
    if #activeStages == 0 then
        activeStages[1] = {
            provider = Config.BankServer.Hacking.provider or 'mgc',
            game = (Config.BankServer.Hacking.providers and Config.BankServer.Hacking.providers.mgc and Config.BankServer.Hacking.providers.mgc.game) or 'anagram',
            settings = (Config.BankServer.Hacking.providers and Config.BankServer.Hacking.providers.mgc and Config.BankServer.Hacking.providers.mgc.settings) or {}
        }
    end

    local currentStageIndex = 1
    local totalStages = #activeStages
    
    -- Recursive function to handle stages
    local function PlayNextStage()
        if Config.Debug then print('[BankServer] PlayNextStage called. Index:', currentStageIndex, 'Total:', totalStages) end
        
        if currentStageIndex > totalStages then
            if Config.Debug then print('[BankServer] All stages finished. Starting final transfer.') end
            -- ALL STAGES COMPLETE
            -- Progress bar for final transfer
            if lib.progressBar({
                duration = Config.BankServer.Hacking.transferDuration or 10000,
                label = L('hack_in_progress') or 'Transferring Data...',
                useWhileDead = false,
                canCancel = false,
                disable = { move = true, car = true, combat = true },
                anim = {
                    dict = 'anim@heists@ornate_bank@hack',
                    clip = 'hack_loop' 
                }
            }) then
                 lib.notify({
                    title = 'System',
                    description = L('hack_transfer_complete') or 'Transfer Complete!',
                    type = 'success'
                })
                TriggerServerEvent('banking:server:hackSuccess')
            else
                TriggerServerEvent('banking:server:hackFailed')
            end
            return
        end

        local stageConfig = activeStages[currentStageIndex]
        if not stageConfig then 
             if Config.Debug then print('[BankServer] Critical Error: Missing stage config for index', currentStageIndex) end
             TriggerServerEvent('banking:server:hackFailed')
             return 
        end
        
        local stageLabel = stageConfig.label and L(stageConfig.label) or ('Stage ' .. currentStageIndex)

        -- Progress bar BETWEEN stages (if not first)
        if currentStageIndex > 1 then
             if Config.Debug then print('[BankServer] Showing inter-stage progress bar.') end
             -- Show stage success notification
             lib.notify({
                title = 'Hacking System',
                description = L('hack_stage_complete'):gsub('{stage}', currentStageIndex-1):gsub('{total}', totalStages),
                type = 'success',
                duration = 3000
            })
        end

        if Config.Debug then print('[BankServer] Notifying stage start:', stageLabel) end
        -- Show notification for current stage start
        lib.notify({
            title = 'Hacking System',
            description = stageLabel .. ' (' .. currentStageIndex .. '/' .. totalStages .. ')',
            type = 'info',
            duration = 5000
        })

        -- Execute Minigame based on provider
        local provider = stageConfig.provider or 'mgc'
        
        -- Wait a moment to ensure NUI is ready for next game
        Wait(500)
        
        if provider == 'mgc' then
            if GetResourceState('mgc') ~= 'started' then
                Banking.Notify({type = 'error', description = L('error_mgc_missing')})
                return
            end
            
            local gameName = stageConfig.game or 'anagram'
            local gameSettings = stageConfig.settings or {}
            
            if Config.Debug then print('[BankServer] Starting MGC game:', gameName, 'Stage:', currentStageIndex) end

            exports.mgc:start_game({
                game = gameName,
                data = gameSettings
            }, function(result)
                if Config.Debug then print('[BankServer] MGC Result received for', gameName) end
                if Config.Debug then print('[BankServer] Result data:', json.encode(result)) end
                
                -- MGC returns result object or boolean depending on version, safely handle both
                local won = false
                if type(result) == 'table' then won = result.success else won = result end
                
                if won then
                    if Config.Debug then print('[BankServer] Stage won. Current Index:', currentStageIndex) end
                    
                    -- PROGRESS BAR AFTER SUCCESS (Before moving to next stage)
                    -- Don't show if it's the very last stage (PlayNextStage handles final transfer)
                    if currentStageIndex < totalStages then
                         if Config.Debug then print('[BankServer] Starting progress bar task...') end
                         if not lib.progressBar({
                            duration = 4000,
                            label = L('hack_stage_complete'):gsub('{stage}', currentStageIndex):gsub('{total}', totalStages),
                            useWhileDead = false,
                            canCancel = false,
                            disable = { move = true, car = true, combat = true },
                            anim = {
                                dict = 'anim@heists@ornate_bank@hack',
                                clip = 'hack_loop' 
                            }
                        }) then
                            if Config.Debug then print('[BankServer] Progress bar cancelled.') end
                            TriggerServerEvent('banking:server:hackFailed')
                            return
                        end
                         if Config.Debug then print('[BankServer] Progress bar finished.') end
                    end
                    
                    currentStageIndex = currentStageIndex + 1
                    if Config.Debug then print('[BankServer] Incrementing index to', currentStageIndex) end
                    PlayNextStage()
                else
                    if Config.Debug then print('[BankServer] Stage failed.') end
                    TriggerServerEvent('banking:server:hackFailed')
                end
            end)
            
        elseif provider == 'ps-ui' then
            -- PS-UI Integration
            local gameName = stageConfig.game or 'circle'
            if Config.Debug then print('[BankServer] Starting PS-UI game:', gameName) end
            
            -- Basic mapping for ps-ui exports
            if gameName == 'circle' then
                exports['ps-ui']:Circle(function(success)
                    if success then
                        currentStageIndex = currentStageIndex + 1
                        PlayNextStage()
                    else
                        TriggerServerEvent('banking:server:hackFailed')
                    end
                end, stageConfig.settings.numberOfCircles or 2, stageConfig.settings.ms or 10)
            elseif gameName == 'maze' then
                exports['ps-ui']:Maze(function(success)
                    if success then
                        currentStageIndex = currentStageIndex + 1
                        PlayNextStage()
                    else
                        TriggerServerEvent('banking:server:hackFailed')
                    end
                end, stageConfig.settings.time or 30)
            elseif gameName == 'scrambler' then
                exports['ps-ui']:Scrambler(function(success)
                    if success then
                        currentStageIndex = currentStageIndex + 1
                        PlayNextStage()
                    else
                        TriggerServerEvent('banking:server:hackFailed')
                    end
                end, stageConfig.settings.type or "numeric", stageConfig.settings.time or 30, stageConfig.settings.mirrored or 0)
            else
                -- Fallback / Generic
                if Config.Debug then print('[BankServer] Unknown ps-ui game, skipping stage.') end
                currentStageIndex = currentStageIndex + 1
                PlayNextStage()
            end

        elseif provider == 'ox_lib' then
            -- OX_LIB Integration
            local difficulty = stageConfig.settings.difficulty or 'easy'
            local inputs = stageConfig.settings.inputs or {'w', 'a', 's', 'd'}
            
            if Config.Debug then print('[BankServer] Starting ox_lib skillCheck:', difficulty) end

            local success = lib.skillCheck(difficulty, inputs)
            if success then
                 currentStageIndex = currentStageIndex + 1
                 PlayNextStage()
            else
                 TriggerServerEvent('banking:server:hackFailed')
            end
        end
    end

    -- Start the chain
    PlayNextStage()
end)

---Trigger bank hack (can be called from other scripts)
function StartBankHack()
    TriggerServerEvent('banking:server:startBankHack')
end

---Start bank restore minigame (Police)
function StartRestore()
    local restoreConfig = Config.BankServer.Restore or {}
    local gameName = restoreConfig.minigameGame or 'circuit_trace'
    local gameData = restoreConfig.minigameData or { timer = 15000 }

    if GetResourceState('mgc') == 'started' then
        exports.mgc:start_game({
            game = gameName,
            data = gameData
        }, function(result)
            if result and result.success then
                -- Progress bar for "Rebooting..."
                if lib.progressBar({
                    duration = restoreConfig.duration or 5000,
                    label = L('reboot_system_progress') or 'System Reboot...',
                    useWhileDead = false,
                    canCancel = false,
                    disable = { move = true, car = true, combat = true },
                    anim = {
                        dict = 'anim@heists@ornate_bank@hack',
                        clip = 'hack_loop' 
                    }
                }) then
                    TriggerServerEvent('banking:server:restoreServer')
                end
            else
                 Banking.Notify({type = 'error', description = L('restore_failed')})
            end
        end)
    else
        -- Fallback if MGC missing
         TriggerServerEvent('banking:server:restoreServer')
    end
end

-- Export
exports('StartBankHack', StartBankHack)
exports('StartRestore', StartRestore)

-- ============================================================================
-- OX_TARGET INTEGRATION
-- ============================================================================

CreateThread(function()
    if not Config.BankServer.Enabled then return end
    if GetResourceState('ox_target') ~= 'started' then
        print('^3[BankServer] ox_target not found, hack interaction disabled^7')
        return
    end
    
    exports.ox_target:addBoxZone({
        coords = Config.BankServer.Hacking.requiredLocation,
        size = vec3(2, 2, 2),
        rotation = 0,
        debug = Config.BankServer.Debug,
        options = {
            {
                name = 'hack_bank_server',
                icon = 'fas fa-laptop-code',
                label = L('hack_bank_server') or 'Server hacken',
                onSelect = function()
                    StartBankHack()
                end,
                distance = 2.5,
                -- Only show if server is online
                canInteract = function()
                    return serverStatus.online
                end
            },
            {
                name = 'restore_bank_server',
                icon = 'fas fa-server',
                label = L('restore_system'),
                groups = Config.BankServer.Hacking.policeJob,
                onSelect = function()
                    StartRestore()
                end,
                distance = 2.5,
                -- Only show if server is OFFLINE
                canInteract = function()
                    return not serverStatus.online
                end
            }
        }
    })
    
    if Config.BankServer.Debug then
        print('[BankServer] ox_target zone created at:', Config.BankServer.Hacking.requiredLocation)
    end
end)

-- ============================================================================
-- BIG NOTIFICATION SYSTEM
-- ============================================================================

---Show big prominent notification in center of screen
RegisterNetEvent('banking:client:showBigNotification', function(data)
    if Config.Debug then
        print('[BankServer Client] Showing big notification:', json.encode(data))
    end
    
    SendNUIMessage({
        action = 'showBigNotification',
        data = data
    })
end)

---Create police blip for bank hack
RegisterNetEvent('banking:client:policeBlip', function(coords)
    local blipConfig = Config.BankServer.Hacking.policeBlip or {}
    local transG = blipConfig.alpha or 250
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    
    SetBlipSprite(blip, blipConfig.sprite or 161)
    SetBlipScale(blip, blipConfig.scale or 2.0)
    SetBlipColour(blip, blipConfig.color or 1) -- Red
    SetBlipDisplay(blip, 4)
    SetBlipAlpha(blip, transG)
    SetBlipFlashes(blip, blipConfig.flash ~= false)
    
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString('10-90: Bank Hack In Progress')
    EndTextCommandSetBlipName(blip)
    
    -- Blip animation/fade out
    local blipTime = blipConfig.time or 60 -- Seconds
    while blipTime > 0 do
        Wait(1000)
        blipTime = blipTime - 1
    end
    
    RemoveBlip(blip)
end)
