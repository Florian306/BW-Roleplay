local activeFrequencies = {}

if not GlobalState.JammedTowers then
    GlobalState.JammedTowers = {}
end

-- Listener for YaCA frequency changes
RegisterNetEvent('server:yaca:changeRadioFrequency', function(channel, frequency)
    local src = source
    if not activeFrequencies[src] then activeFrequencies[src] = {} end
    activeFrequencies[src][channel] = frequency
end)

AddEventHandler('playerDropped', function()
    activeFrequencies[source] = nil
end)

-- Scanner Item Logic
exports.qbx_core:CreateUseableItem(Config.Interaction.ScannerItem, function(source, item)
    TriggerClientEvent('bw_radiojamming:client:useScanner', source)
end)

-- Scan for frequencies around the player
lib.callback.register('bw_radiojamming:server:scanFrequencies', function(source, playerCoords)
    local foundFreqs = {}
    local maxDistance = Config.Interaction.ScanRadius or 50.0

    for src, channels in pairs(activeFrequencies) do
        if src ~= source then
            local targetPed = GetPlayerPed(src)
            if targetPed and targetPed ~= 0 then
                local targetCoords = GetEntityCoords(targetPed)
                local dist = #(playerCoords - targetCoords)
                if dist <= maxDistance then
                    for _, freq in pairs(channels) do
                        if freq and freq ~= "0" and freq ~= "" then
                            -- Store unique frequencies
                            foundFreqs[freq] = true
                        end
                    end
                end
            end
        end
    end

    local result = {}
    for f, _ in pairs(foundFreqs) do
        table.insert(result, f)
    end
    return result
end)

-- Sabotage Logic
lib.callback.register('bw_radiojamming:server:jamTower', function(source, towerIndex, frequency)
    local src = source
    -- Check if player has item
    local count = exports.ox_inventory:GetItemCount(src, Config.Interaction.HackItem)
    if count < 1 then return false end

    -- Remove item if configured (we do this on fail normally, but here we can remove durability or just return true)
    
    local jammed = GlobalState.JammedTowers
    jammed[tostring(towerIndex)] = {
        frequency = frequency,
        timestamp = os.time()
    }
    GlobalState.JammedTowers = jammed

    -- Auto Reset
    if Config.Jamming.Duration > 0 then
        SetTimeout(Config.Jamming.Duration * 1000, function()
            local currentJammed = GlobalState.JammedTowers
            if currentJammed[tostring(towerIndex)] then
                currentJammed[tostring(towerIndex)] = nil
                GlobalState.JammedTowers = currentJammed
            end
        end)
    end

    return true
end)

RegisterNetEvent('bw_radiojamming:server:hackFailed', function()
    local src = source
    if Config.Interaction.DestroyItemOnFail then
        exports.ox_inventory:RemoveItem(src, Config.Interaction.HackItem, 1)
    end
end)

RegisterNetEvent('bw_radiojamming:server:policeAlert', function(coords)
    if not Config.PoliceAlert.Enabled then return end
    if math.random(1, 100) <= Config.PoliceAlert.Chance then
        local players = exports.qbx_core:GetQBPlayers()
        for _, v in pairs(players) do
            if v.PlayerData.job.name == 'police' or v.PlayerData.job.type == 'leo' then
                TriggerClientEvent('ox_lib:notify', v.PlayerData.source, {
                    title = 'DISPATCH',
                    description = 'Netzwerkanomalie an Strom/Funkmast gemeldet!',
                    type = 'warning'
                })
            end
        end
    end
end)
