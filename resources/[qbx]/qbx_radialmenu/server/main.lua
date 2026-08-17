AddStateBagChangeHandler('qbx_medical:deathState', nil, function(bagName, _, value)
    local playerId = GetPlayerFromStateBagName(bagName)
    TriggerClientEvent('radialmenu:client:deadradial', playerId, value == 2 or value == 3)
end)

-- qb-amublancejob compatibility
RegisterNetEvent('hospital:server:SetDeathStatus', function(isDead)
    TriggerClientEvent('radialmenu:client:deadradial', source, isDead)
end)

lib.callback.register('qbx_radialmenu:server:isAdmin', function(source)
    return IsPlayerAceAllowed(source, 'admin')
end)

RegisterNetEvent('qbx_radialmenu:server:giveKeysAdmin', function(netId)
    local src = source
    if not IsPlayerAceAllowed(src, 'admin') then
        exports.qbx_core:Notify(src, 'Keine Berechtigung!', 'error')
        return
    end

    local vehicle = NetworkGetEntityFromNetworkId(netId)
    if not vehicle or vehicle == 0 then
        exports.qbx_core:Notify(src, locale('error.no_vehicle_found') or 'Kein Fahrzeug gefunden', 'error')
        return
    end

    exports['qs-vehiclekeys']:GiveKeys(src, vehicle)
end)
