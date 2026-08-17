local qbx = exports.qbx_core

-- Config
local DECREASE_INTERVAL = 3 * 60 * 1000 -- 3 minutes
local HYGIENE_DECREASE_AMOUNT = 1
local DENTAL_DECREASE_AMOUNT = 0.5

-- State variables
local ptfxLoaded = false

-- Request Ptfx
local function requestPtfx(assetName)
    lib.requestNamedPtfxAsset(assetName, 1000)
    ptfxLoaded = true
end

-- Decrease Loop
CreateThread(function()
    while true do
        Wait(DECREASE_INTERVAL)
        local playerData = qbx:GetPlayerData()
        if playerData and playerData.metadata then
            local currentHygiene = playerData.metadata['hygiene'] or 100
            local currentDental = playerData.metadata['dental'] or 100
            
            if currentHygiene > 0 then
                TriggerServerEvent('bw_hygiene:server:restoreStatus', 'hygiene', -HYGIENE_DECREASE_AMOUNT)
            end
            
            if currentDental > 0 then
                TriggerServerEvent('bw_hygiene:server:restoreStatus', 'dental', -DENTAL_DECREASE_AMOUNT)
            end
        end
    end
end)

-- Negative Effects Loop
CreateThread(function()
    while true do
        Wait(15000) -- Check every 15 seconds for effects
        local playerData = qbx:GetPlayerData()
        
        if playerData and playerData.metadata and not playerData.metadata.isdead then
            local hygiene = playerData.metadata['hygiene'] or 100
            local dental = playerData.metadata['dental'] or 100
            local ped = cache.ped
            
            -- Dental Effects (Karies)
            if dental <= 0 then
                -- random pain animation
                if math.random(1, 100) <= 30 then
                    lib.requestAnimDict('misscarsteal4@actor', 1000)
                    TaskPlayAnim(ped, 'misscarsteal4@actor', 'stumble', 8.0, 8.0, 3000, 49, 0, false, false, false)
                    SetTimecycleModifier('drug_wobble')
                    Wait(3000)
                    ClearTimecycleModifier()
                    
                    local health = GetEntityHealth(ped)
                    if health > 110 then
                        SetEntityHealth(ped, health - 2) -- tiny damage
                    end
                end
            end
            
            -- Hygiene Effects
            if hygiene < 10 then
                -- random coughing
                if math.random(1, 100) <= 30 then
                    lib.requestAnimDict('timetable@gardener@smoking_joint', 1000)
                    TaskPlayAnim(ped, 'timetable@gardener@smoking_joint', 'idle_cough', 8.0, 8.0, 2000, 49, 0, false, false, false)
                end
                
                -- flies ptfx
                if not ptfxLoaded then
                    requestPtfx('core')
                end
                UseParticleFxAssetNextCall('core')
                local ptfx = StartNetworkedParticleFxNonLoopedOnEntity('ent_sht_fly_swarm', ped, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, false, false, false)
            end
        end
    end
end)

-- Items Events
RegisterNetEvent('bw_hygiene:client:useToothbrush', function()
    local ped = cache.ped
    if lib.progressBar({
        duration = 10000,
        label = 'Zähne putzen...',
        useWhileDead = false,
        canCancel = true,
        disable = { car = true, move = false, combat = true },
        anim = {
            dict = 'mp_player_intdrink', -- fallback animation if toothbrush anim not found, or 'anim@mp_player_intselfiebrolly'
            clip = 'loop_bottle' 
        },
        prop = {
            model = `prop_toothbrush_01`, -- assuming this prop exists, if not use a generic small prop
            pos = vec3(0.01, 0.01, 0.02),
            rot = vec3(0.0, 0.0, -1.5)
        },
    }) then
        TriggerServerEvent('bw_hygiene:server:restoreStatus', 'dental', 30)
    else
        lib.notify({ title = 'Abgebrochen', type = 'error' })
    end
end)

RegisterNetEvent('bw_hygiene:client:useSoap', function()
    local ped = cache.ped
    if lib.progressBar({
        duration = 5000,
        label = 'Waschen...',
        useWhileDead = false,
        canCancel = true,
        disable = { car = true, move = false, combat = true },
        anim = {
            dict = 'amb@world_human_bum_wash@male@high@idle_a',
            clip = 'idle_a'
        }
    }) then
        TriggerServerEvent('bw_hygiene:server:restoreStatus', 'hygiene', 20)
        TriggerServerEvent('bw_hygiene:server:removeItem', 'soap')
    end
end)

RegisterNetEvent('bw_hygiene:client:useDeodorant', function()
    local ped = cache.ped
    if lib.progressBar({
        duration = 3000,
        label = 'Deo benutzen...',
        useWhileDead = false,
        canCancel = true,
        disable = { car = true, move = false, combat = true },
        anim = {
            dict = 'clothingshirt',
            clip = 'try_shirt_positive_a'
        }
    }) then
        TriggerServerEvent('bw_hygiene:server:restoreStatus', 'hygiene', 15)
        TriggerServerEvent('bw_hygiene:server:removeItem', 'deodorant')
    end
end)

-- ox_target Shower Integration
CreateThread(function()
    local showerModels = {
        `prop_shower_rack_1`,
        `prop_shower_rack_2`,
        `v_serv_ctube_empty`,
        `v_res_des_shower`
    }
    
    exports.ox_target:addModel(showerModels, {
        {
            name = 'bw_hygiene_shower',
            icon = 'fa-solid fa-shower',
            label = 'Duschen',
            onSelect = function()
                local ped = cache.ped
                if lib.progressBar({
                    duration = 15000,
                    label = 'Duschen...',
                    useWhileDead = false,
                    canCancel = true,
                    disable = { move = true, combat = true, car = true },
                    anim = {
                        dict = 'mp_safehouseshower@male@',
                        clip = 'male_shower_idle_b'
                    }
                }) then
                    TriggerServerEvent('bw_hygiene:server:restoreStatus', 'hygiene', 100)
                end
            end
        }
    })
end)
