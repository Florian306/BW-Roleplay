local qbx = exports.qbx_core

-- Init default metadata for hygiene and dental
AddEventHandler('QBCore:Server:PlayerLoaded', function(Player)
    local hygiene = Player.PlayerData.metadata['hygiene']
    local dental = Player.PlayerData.metadata['dental']
    
    if hygiene == nil then
        Player.Functions.SetMetaData('hygiene', 100)
    end
    if dental == nil then
        Player.Functions.SetMetaData('dental', 100)
    end
end)

-- Hook into item use to block solid food if dental is 0
exports.ox_inventory:registerHook('useItem', function(payload)
    local src = payload.source
    local item = payload.item
    
    if item and item.client and item.client.status and item.client.status.hunger then
        local Player = exports.qbx_core:GetPlayer(src)
        if Player then
            local dental = Player.PlayerData.metadata['dental'] or 100
            if dental <= 0 then
                TriggerClientEvent('ox_lib:notify', src, {
                    title = 'Zahnschmerzen',
                    description = 'Deine Zähne sind zu kaputt und schmerzen, um feste Nahrung zu essen!',
                    type = 'error'
                })
                return false -- block the item usage
            end
        end
    end
    return true
end)

-- Items Setup
exports.qbx_core:CreateUseableItem('toothbrush', function(source, item)
    local Player = exports.qbx_core:GetPlayer(source)
    if not Player then return end
    
    -- Client animation handling
    TriggerClientEvent('bw_hygiene:client:useToothbrush', source)
end)

exports.qbx_core:CreateUseableItem('soap', function(source, item)
    local Player = exports.qbx_core:GetPlayer(source)
    if not Player then return end
    
    -- Check if near a shower in client maybe? For soap we just let them use it anywhere for a small boost
    TriggerClientEvent('bw_hygiene:client:useSoap', source)
end)

exports.qbx_core:CreateUseableItem('deodorant', function(source, item)
    local Player = exports.qbx_core:GetPlayer(source)
    if not Player then return end
    
    TriggerClientEvent('bw_hygiene:client:useDeodorant', source)
end)

-- Callbacks to restore status after animation
RegisterNetEvent('bw_hygiene:server:restoreStatus', function(type, amount)
    local src = source
    local Player = exports.qbx_core:GetPlayer(src)
    if not Player then return end
    
    if type == 'dental' then
        local current = Player.PlayerData.metadata['dental'] or 100
        local new = math.min(100, current + amount)
        Player.Functions.SetMetaData('dental', new)
        if amount > 0 then
            TriggerClientEvent('ox_lib:notify', src, { title = 'Zähne geputzt', type = 'success' })
        end
    elseif type == 'hygiene' then
        local current = Player.PlayerData.metadata['hygiene'] or 100
        local new = math.min(100, current + amount)
        Player.Functions.SetMetaData('hygiene', new)
        if amount > 0 then
            TriggerClientEvent('ox_lib:notify', src, { title = 'Erfrischt', type = 'success' })
        end
    end
end)

-- Remove item for soap and deodorant (toothbrush is not removed)
RegisterNetEvent('bw_hygiene:server:removeItem', function(itemName)
    local src = source
    exports.ox_inventory:RemoveItem(src, itemName, 1)
end)

-- Medic command to fix teeth
lib.addCommand('fixteeth', {
    help = 'Repariere die Zähne eines Spielers (Nur Medic/Admin)',
    params = {
        {
            name = 'target',
            type = 'playerId',
            help = 'Spieler ID',
        }
    },
    restricted = 'group.admin' -- You can change this to a medic job check or keep admin
}, function(source, args)
    local target = args.target
    local Player = exports.qbx_core:GetPlayer(target)
    
    if Player then
        Player.Functions.SetMetaData('dental', 100)
        TriggerClientEvent('ox_lib:notify', source, { title = 'Zähne repariert!', type = 'success' })
        TriggerClientEvent('ox_lib:notify', target, { title = 'Deine Zähne wurden repariert!', type = 'success' })
    else
        TriggerClientEvent('ox_lib:notify', source, { title = 'Spieler nicht gefunden', type = 'error' })
    end
end)

lib.addCommand('checkhygiene', {
    help = 'Überprüfe deine Hygiene-Werte',
}, function(source, args)
    local Player = exports.qbx_core:GetPlayer(source)
    if Player then
        local hygiene = Player.PlayerData.metadata['hygiene'] or 100
        local dental = Player.PlayerData.metadata['dental'] or 100
        
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Hygiene-Status',
            description = ('Körperhygiene: %s%%\nZahngesundheit: %s%%'):format(hygiene, dental),
            type = 'info'
        })
    end
end)
