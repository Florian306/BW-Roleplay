lib.addCommand('relog', {
    help = 'Reloggt deinen Charakter und bringt dich zur Charakterauswahl zurück.',
}, function(source)
    exports.qbx_core:Logout(source)
end)

lib.addCommand('uncuff', {
    help = 'Entfesselt dich selbst.',
    restricted = 'group.admin',
}, function(source)
    local player = exports.qbx_core:GetPlayer(source)
    if player then
        if player.PlayerData.metadata.ishandcuffed then
            TriggerClientEvent('police:client:GetCuffed', source, -1)
        else
            exports.qbx_core:Notify(source, 'Du bist nicht gefesselt!', 'error')
        end
    end
end)

-- Override standard /dv command to clean up vehicle keys from inventory
lib.addCommand('dv', {
    help = 'Löscht ein Fahrzeug in der Nähe und entfernt dessen Schlüssel.',
    params = {
        { name = 'radius', help = 'Radius in Metern (optional)', type = 'number', optional = true }
    },
    restricted = 'group.admin'
}, function(source, args)
    TriggerClientEvent('bw_utils:client:deleteVehicle', source, args.radius)
end)

RegisterNetEvent('bw_utils:server:deleteVehicles', function(netIds)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end
    
    -- 1. Security Check: Ensure the player is an admin
    if not IsPlayerAceAllowed(tostring(src), 'command.dv') and not IsPlayerAceAllowed(tostring(src), 'admin') then
        exports.qbx_core:Notify(src, 'Keine Berechtigung!', 'error')
        return
    end

    -- 2. Security Check: Validate payload structure
    if type(netIds) ~= 'table' then return end
    if #netIds > 100 then
        -- Prevent exploiters from mass deleting everything by sending massive tables
        print(('[SECURITY] Spieler %s (%s) hat versucht, zu viele Entitäten (%s) auf einmal zu löschen!'):format(player.PlayerData.name, src, #netIds))
        return
    end

    for i = 1, #netIds do
        local vehicle = NetworkGetEntityFromNetworkId(netIds[i])
        if vehicle and DoesEntityExist(vehicle) then
            -- 3. Security Check: Ensure the entity is actually a vehicle (Type 2 is vehicle)
            if GetEntityType(vehicle) == 2 then
                DeleteEntity(vehicle)
            end
        end
    end
end)

-- Admin command to clear gunpowder (GSR)
lib.addCommand('cleargsr', {
    help = 'Entfernt den Schießpulver-Status von einem Spieler (oder dir selbst).',
    params = {
        { name = 'id', help = 'Spieler-ID (optional)', type = 'number', optional = true }
    },
    restricted = 'group.admin'
}, function(source, args)
    local targetId = args.id or source
    local target = exports.qbx_core:GetPlayer(targetId)
    if target then
        TriggerClientEvent('evidence:client:clearGSR', targetId)
        if targetId ~= source then
            exports.qbx_core:Notify(source, ('Schießpulver für Spieler ID %s entfernt.'):format(targetId), 'success')
        end
    else
        exports.qbx_core:Notify(source, 'Ungültige Spieler-ID!', 'error')
    end
end)
