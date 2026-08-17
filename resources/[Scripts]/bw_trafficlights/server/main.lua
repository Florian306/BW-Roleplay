RegisterNetEvent('bw_trafficlights:server:fine', function(amount)
    local src = source
    local Player = exports.qbx_core:GetPlayer(src)
    
    if Player then
        -- Withdraw money from bank
        if Player.Functions.RemoveMoney('bank', amount, "Rotlichtverstoß") then
            TriggerClientEvent('ox_lib:notify', src, {
                title = "Blitzer!",
                description = "Du bist über eine rote Ampel gefahren! Strafe: $" .. amount,
                type = "error"
            })
        else
            -- If bank has not enough money, take cash
            Player.Functions.RemoveMoney('cash', amount, "Rotlichtverstoß")
            TriggerClientEvent('ox_lib:notify', src, {
                title = "Blitzer!",
                description = "Du bist über eine rote Ampel gefahren! Strafe: $" .. amount,
                type = "error"
            })
        end
    end
end)
