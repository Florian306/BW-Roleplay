local towersConfig = {
    vector3(2572,5397,56), vector3(2663,4972,56), vector3(2892,3911,56), vector3(2720,3304,64),
    vector3(2388,2949,64), vector3(1830,2368,64), vector3(1650,1316,102), vector3(1363,680,102),
    vector3(918,230,92), vector3(567,303,58), vector3(-47,-666,74), vector3(-585,-902,53),
    vector3(2572,5397,56), vector3(2338,5940,77), vector3(1916,6244,65), vector3(1591,6371,42),
    vector3(953,6504,42), vector3(76,6606,42), vector3(408,6587,42), vector3(-338,-579,48),
    vector3(-293,-632,47), vector3(-269,-962,143), vector3(98,-870,136), vector3(-214,-744,219),
    vector3(-166,-590,199), vector3(124,-654,261), vector3(149,-769,261), vector3(580,89,117),
    vector3(423,15,151), vector3(424,18,151), vector3(551,-28,93), vector3(305,-284,68),
    vector3(299,-313,68), vector3(1240,-1090,44), vector3(-418,-2804,14), vector3(802,-2996,27),
    vector3(253,-3145,39), vector3(207,-3145,39), vector3(207,-3307,39), vector3(247,-3307,39),
    vector3(484,-2178,40), vector3(548,-2219,67), vector3(-701,58,68), vector3(-696,208,139),
    vector3(-769,255,134), vector3(-150,-150,96), vector3(-202,-327,65), vector3(-1913,-3031,22),
    vector3(-1918,-3028,22), vector3(-1039,-2385,27), vector3(-1042,-2390,27), vector3(-1583,-3216,28),
    vector3(-1590,-3212,28), vector3(-1308,-2626,36), vector3(-1311,-2624,36), vector3(-984,-2778,48),
    vector3(-991,-2774,48), vector3(-556,-119,50), vector3(-619,-106,51), vector3(-1167,-575,40),
    vector3(-1152,-443,42), vector3(-1156,-498,49), vector3(-1290,-445,106), vector3(-928,-383,135),
    vector3(-902,-443,170), vector3(-770,-786,83), vector3(-824,-719,120), vector3(-598,-917,35),
    vector3(-678,-717,54), vector3(-669,-804,31), vector3(-1463,-526,83), vector3(-1525,-596,66),
    vector3(-1375,-465,83), vector3(-1711,478,127), vector3(-2311,335,187), vector3(-2214,342,198),
    vector3(-2234,187,193), vector3(202,1204,230), vector3(217,1140,230), vector3(668,590,136),
    vector3(722,562,134), vector3(838,510,138), vector3(773,575,138), vector3(735,231,145),
    vector3(450,5566,795), vector3(-449,6019,35), vector3(-142,6286,39), vector3(-368,6105,38),
    vector3(2792,5996,355), vector3(2796,5992,354), vector3(3460,3653,51), vector3(3459,3659,51),
    vector3(3615,3642,51), vector3(3614,3636,51), vector3(-2180,3252,54), vector3(-2124,3219,54),
    vector3(-2050,3178,54), vector3(1858,3694,37), vector3(1695,3614,37), vector3(1692,2532,60),
    vector3(1692,2647,60), vector3(1824,2574,60), vector3(1407,2117,104)
}

CreateThread(function()
    -- Setup Targets
    exports.ox_target:addModel(Config.Interaction.Models, {
        {
            name = 'bw_radiojamming:hack',
            icon = 'fas fa-broadcast-tower',
            label = 'Funkmast manipulieren',
            distance = 15.0, -- Increased distance because large props have their origin far away
            onSelect = function(data)
                startHack(data.entity)
            end,
            canInteract = function(entity, distance, coords, name, bone)
                return not IsEntityDead(PlayerPedId())
            end
        }
    })
end)

function getNearestYaCATowerIndex(coords)
    local nearestDist = -1
    local nearestIndex = -1

    for i, towerCoords in ipairs(towersConfig) do
        local dist = #(coords - towerCoords)
        if nearestDist == -1 or dist < nearestDist then
            nearestDist = dist
            -- YaCA usually is 0-indexed in JS, so we subtract 1
            nearestIndex = i - 1
        end
    end
    return nearestIndex
end

function startHack(entity)
    local hasItem = exports.ox_inventory:Search('count', Config.Interaction.HackItem)
    if hasItem < 1 then
        lib.notify({ title = 'Fehler', description = 'Du benötigst einen USB-Stick ('..Config.Interaction.HackItem..')', type = 'error' })
        return
    end

    local ped = PlayerPedId()
    TaskTurnPedToFaceEntity(ped, entity, 1000)
    Wait(1000)

    -- Play animation
    lib.requestAnimDict("anim@heists@prison_heiststation@cop_reactions", 1000)
    TaskPlayAnim(ped, "anim@heists@prison_heiststation@cop_reactions", "cop_b_idle", 8.0, 8.0, -1, 1, 0, false, false, false)

    -- MGC Minigame
    local success = false
    local p = promise.new()

    if GetResourceState('mgc') == 'started' then
        exports.mgc:start_game({
            game = 'signal_wave',
            data = { difficulty = 3 }
        }, function(result)
            p:resolve(result and result.success)
        end)
        success = Citizen.Await(p)
    else
        -- Fallback to ox_lib if mgc not found
        success = lib.skillCheck({'easy', 'easy', 'medium'})
    end

    ClearPedTasks(ped)

    if success then
        -- Ask for frequency
        local input = lib.inputDialog('Frequenz Sabotage', {
            {type = 'input', label = 'Ziel-Frequenz', description = 'Leer lassen um ALLE zu stören', placeholder = 'z.B. 1'},
        })
        
        if not input then return end
        
        local targetFreq = input[1] or "ALL"
        if targetFreq == "" then targetFreq = "ALL" end

        local entityCoords = GetEntityCoords(entity)
        local towerIndex = getNearestYaCATowerIndex(entityCoords)

        if towerIndex ~= -1 then
            local jammed = lib.callback.await('bw_radiojamming:server:jamTower', false, towerIndex, targetFreq)
            if jammed then
                lib.notify({ title = 'Erfolg', description = 'Mast manipuliert. Frequenz '..targetFreq..' gestört.', type = 'success' })
                TriggerServerEvent('bw_radiojamming:server:policeAlert', entityCoords)
                
                -- Sparks effect
                if Config.Jamming.SparksEffect then
                    CreateThread(function()
                        lib.requestNamedPtfxAsset("core")
                        UseParticleFxAssetNextCall("core")
                        local ptfx = StartParticleFxLoopedOnEntity("ent_dst_elec_fire_sp", entity, 0.0, 0.0, 0.5, 0.0, 0.0, 0.0, 1.0, false, false, false)
                        Wait(Config.Jamming.Duration * 1000)
                        StopParticleFxLooped(ptfx, 0)
                    end)
                end
            end
        end
    else
        lib.notify({ title = 'Fehlgeschlagen', description = 'Du hast einen Kurzschluss verursacht.', type = 'error' })
        TriggerServerEvent('bw_radiojamming:server:hackFailed')
        TriggerServerEvent('bw_radiojamming:server:policeAlert', GetEntityCoords(entity))
    end
end

-- Scanner Logic
RegisterNetEvent('bw_radiojamming:client:useScanner', function()
    local ped = PlayerPedId()
    lib.requestAnimDict("cellphone@", 1000)
    TaskPlayAnim(ped, "cellphone@", "cellphone_text_read_base", 8.0, 8.0, -1, 49, 0, false, false, false)

    local prop = CreateObject(GetHashKey("prop_cs_tablet"), 0, 0, 0, true, true, true)
    AttachEntityToEntity(prop, ped, GetPedBoneIndex(ped, 28422), -0.05, 0.0, 0.0, 0.0, 0.0, 0.0, true, true, false, true, 1, true)

    if lib.progressCircle({
        duration = 3000,
        position = 'bottom',
        useWhileDead = false,
        canCancel = true,
        disable = {
            car = true,
            combat = true
        },
    }) then
        local freqs = lib.callback.await('bw_radiojamming:server:scanFrequencies', false, GetEntityCoords(ped))
        
        SetNuiFocus(true, true)
        SendNUIMessage({
            action = 'openScanner',
            frequencies = freqs
        })
    end

    DeleteObject(prop)
    ClearPedTasks(ped)
end)

RegisterNUICallback('closeScanner', function(data, cb)
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'closeScanner' })
    cb('ok')
end)
