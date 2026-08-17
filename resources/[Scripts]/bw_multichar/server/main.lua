lib.callback.register('bw_multichar:server:setBucket', function(source, bucket)
    SetPlayerRoutingBucket(source, bucket)
    return true
end)

-- Playtime Tracker
CreateThread(function()
    while true do
        Wait(1000 * 60) -- Every 1 minute
        for _, playerId in ipairs(GetPlayers()) do
            local Player = exports.qbx_core:GetPlayer(tonumber(playerId))
            if Player then
                local currentPlaytime = Player.PlayerData.metadata['playtime'] or 0
                Player.Functions.SetMetaData('playtime', currentPlaytime + 1)
            end
        end
    end
end)

RegisterNetEvent('bw_multichar:server:disconnect', function()
    local src = source
    DropPlayer(src, "Du hast den Server über die Charakterauswahl verlassen.")
end)
