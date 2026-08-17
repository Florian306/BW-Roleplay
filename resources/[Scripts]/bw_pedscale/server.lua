local QBCore = exports['qb-core']:GetCoreObject()

lib.callback.register('bw_pedscale:server:saveHeight', function(source, height)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    
    if not Player then return false end

    -- Save height into player metadata
    Player.Functions.SetMetaData('height', height)
    return true
end)

lib.addCommand('setheight', {
    help = 'Körpergröße eines Spielers setzen (Admin)',
    params = {
        {
            name = 'playerId',
            type = 'playerId',
            help = 'Server ID des Spielers'
        },
        {
            name = 'height',
            type = 'number',
            help = 'Körpergröße in cm (z.B. 180)'
        }
    },
    restricted = 'group.admin'
}, function(source, args, raw)
    local target = args.playerId
    local height = args.height
    
    local Player = QBCore.Functions.GetPlayer(target)
    if not Player then
        TriggerClientEvent('ox_lib:notify', source, {type = 'error', description = 'Spieler nicht gefunden!'})
        return
    end

    if height < 120 or height > 230 then
        TriggerClientEvent('ox_lib:notify', source, {type = 'error', description = 'Ungültige Größe (nur 120 - 230 erlaubt).'})
        return
    end

    Player.Functions.SetMetaData('height', height)
    
    -- Notify Target and Admin
    TriggerClientEvent('bw_pedscale:client:updateHeight', target, height)
    TriggerClientEvent('ox_lib:notify', target, {type = 'success', description = 'Deine Körpergröße wurde von einem Admin auf ' .. height .. 'cm gesetzt.'})
    
    if source ~= 0 then
        TriggerClientEvent('ox_lib:notify', source, {type = 'success', description = 'Größe von ID '..target..' auf '..height..'cm gesetzt.'})
    end
end)
