RegisterNetEvent('bw_illegal_entry:server:setBucket', function()
    local src = source
    local bucket = src + 5000
    SetPlayerRoutingBucket(src, bucket)
    SetRoutingBucketEntityLockdownMode(bucket, 'inactive')
end)

RegisterNetEvent('bw_illegal_entry:server:resetBucket', function()
    local src = source
    SetPlayerRoutingBucket(src, 0)
end)

RegisterNetEvent('bw_illegal_entry:server:wipeCharacter', function()
    local src = source
    local Player = exports.qbx_core:GetPlayer(src)
    if not Player then return end
    
    -- Wipe Money
    Player.Functions.SetMoney('cash', 0, "illegal-entry")
    Player.Functions.SetMoney('bank', 0, "illegal-entry")
    
    -- Set Citizenship Status in Database permanently to 'illegal'
    Player.Functions.SetMetaData('citizenship', 'illegal')
    
    -- Revoke Licenses
    local licenses = Player.PlayerData.metadata['licenses'] or {}
    licenses['drive'] = false
    licenses['weapon'] = false
    Player.Functions.SetMetaData('licenses', licenses)
    
    -- Remove default starter items
    CreateThread(function()
        Wait(2000)
        exports.ox_inventory:RemoveItem(src, 'id_card', 1)
        exports.ox_inventory:RemoveItem(src, 'phone', 1)
        exports.ox_inventory:RemoveItem(src, 'driver_license', 1)
    end)
end)

RegisterNetEvent('bw_illegal_entry:server:givePistol', function()
    local src = source
    local Player = exports.qbx_core:GetPlayer(src)
    if not Player then return end
    exports.ox_inventory:AddItem(src, 'weapon_snspistol', 1, { ammo = 6 })
end)

RegisterNetEvent('bw_illegal_entry:server:giveStarterMoney', function(amount)
    local src = source
    local Player = exports.qbx_core:GetPlayer(src)
    if not Player then return end
    Player.Functions.AddMoney('cash', amount or 50, "illegal-entry-mateo")
end)

RegisterNetEvent('bw_illegal_entry:server:giveFakeID', function(fakeData)
    local src = source
    local Player = exports.qbx_core:GetPlayer(src)
    if not Player then return end

    if type(fakeData) ~= 'table' then
        fakeData = {
            firstname = 'Unbekannt',
            lastname = 'Flüchtling',
            birthdate = '1995-01-01',
            sex = 'MALE',
            nationality = 'GERMAN'
        }
    end

    local metadata = {
        firstname = fakeData.firstname or 'Unbekannt',
        lastname = fakeData.lastname or 'Flüchtling',
        birthdate = fakeData.birthdate or '1995-01-01',
        sex = fakeData.sex or 'MALE',
        nationality = fakeData.nationality or 'GERMAN',
        citizenid = "F" .. math.random(1000000, 9999999) .. "V",
        description = ("Name: %s %s | Geb: %s | %s"):format(fakeData.firstname, fakeData.lastname, fakeData.birthdate, fakeData.nationality)
    }

    exports.ox_inventory:AddItem(src, 'fake_id', 1, metadata)
end)

RegisterNetEvent('bw_illegal_entry:server:removeBoatKeys', function(plate)
    local src = source
    if not plate then return end
    
    TriggerEvent('qs-vehiclekeys:server:RemoveKeys', plate)
    TriggerClientEvent('vehiclekeys:client:RemoveKeys', src, plate)
    
    local items = exports.ox_inventory:GetInventoryItems(src)
    if items then
        for slot, item in pairs(items) do
            if item and (item.name == 'vehiclekeys' or item.name == 'carkey' or item.name == 'keys') then
                if item.metadata and item.metadata.plate == plate then
                    exports.ox_inventory:RemoveItem(src, item.name, 1, item.metadata, slot)
                end
            end
        end
    end
end)

RegisterNetEvent('bw_illegal_entry:server:giveBoatKey', function(plate)
    local src = source
    if not plate then return end
    exports.ox_inventory:AddItem(src, 'vehiclekeys', 1, {
        plate = plate,
        description = "Schlüssel für Fluchtboot (" .. plate .. ")"
    })
    TriggerClientEvent('vehiclekeys:client:SetOwner', src, plate)
end)

RegisterNetEvent('bw_illegal_entry:server:giveIDCard', function()
    local src = source
    local Player = exports.qbx_core:GetPlayer(src)
    if not Player then return end
    exports.ox_inventory:AddItem(src, 'fake_id', 1)
end)

-- EXPORTS FOR IMMIGRATION STATUS CHECK
exports('IsIllegalImmigrant', function(src)
    local Player = exports.qbx_core:GetPlayer(src)
    if not Player then return false end
    return Player.PlayerData.metadata['citizenship'] == 'illegal'
end)

exports('GetCitizenshipStatus', function(src)
    local Player = exports.qbx_core:GetPlayer(src)
    if not Player then return 'legal' end
    return Player.PlayerData.metadata['citizenship'] or 'legal'
end)

-- CALLBACK TO CHECK DRIVING SCHOOL / BANK RESTRICTION
lib.callback.register('bw_illegal_entry:server:canTakeDrivingLicense', function(source)
    local Player = exports.qbx_core:GetPlayer(source)
    if not Player then return false end
    local isIllegal = Player.PlayerData.metadata['citizenship'] == 'illegal'
    if isIllegal then
        return false, "❌ ANMELDUNG ABGELEHNT: Du besitzt keinen legalen Aufenthaltstitel in Baden-Württemberg!"
    end
    return true, "OK"
end)

-- COMMAND TO GRANT LEGAL CITIZENSHIP (ADMIN / LAWYER / GOVERNMENT ROLEPLAY)
lib.addCommand('grantcitizenship', {
    help = 'Erteile einem Bürger die offizielle Staatsbürgerschaft (Legalisierung)',
    params = {
        { name = 'target', type = 'playerId', help = 'Spieler-ID' }
    },
    restricted = 'group.admin'
}, function(source, args)
    local target = args.target
    local Player = exports.qbx_core:GetPlayer(target)
    if not Player then
        return TriggerClientEvent('ox_lib:notify', source, { type = 'error', description = 'Spieler nicht gefunden!' })
    end

    Player.Functions.SetMetaData('citizenship', 'legal')
    TriggerClientEvent('ox_lib:notify', target, {
        type = 'success',
        title = 'STAATSBÜRGERRECHT ERTEILT',
        description = 'Du hast die offizielle Staatsbürgerschaft erhalten! Du kannst nun Führerscheinprüfungen ablegen & Bankkonten nutzen.'
    })
    TriggerClientEvent('ox_lib:notify', source, {
        type = 'success',
        description = 'Staatsbürgerschaft erfolgreich für Spieler ' .. target .. ' eingetragen.'
    })
end)
