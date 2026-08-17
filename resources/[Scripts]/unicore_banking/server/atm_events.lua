-- ============================================================================
-- UniCore Banking - Player Owned ATMs (ATM Tycoon)
-- Server-side Events (Buying & Placing)
-- ============================================================================
print("[Banking DEBUG] Loading server/atm_events.lua...")

-- ============================================================================
local ESX = ESX

-- ============================================================================
-- [1] BUY PRE-PLACED ATM
-- ============================================================================

RegisterNetEvent('unicore_banking:server:buyPreplacedATM')
AddEventHandler('unicore_banking:server:buyPreplacedATM', function(data)
    local src = source

    -- VERY FIRST THING: Tell the client that the server received the event
    TriggerClientEvent('ox_lib:notify', src, { type = 'info', description = 'Server verarbeitet den ATM Kauf...' })

    print("[Banking DEBUG] buyPreplacedATM triggered for src:", src, "data:", json.encode(data))
    local Player = ESX.GetPlayerFromId(src)

    if not Player then return end

    local citizenid = Player.identifier -- Fallback to ESX identifier style if needed

    -- 1. Check ATM Limit
    local count = MySQL.scalar.await('SELECT COUNT(*) FROM player_atms WHERE citizenid = ?', { citizenid })
    if count and count >= Config.ATMTycoon.MaxATMsPerPlayer then
        TriggerClientEvent('ox_lib:notify', src,
            {
                type = 'error',
                description = 'Du hast das ATM-Limit erreicht (' ..
                    Config.ATMTycoon.MaxATMsPerPlayer .. ').'
            })
        return
    end

    -- 2. Check Player Money
    local price = Config.ATMTycoon.ATMPricePreplaced
    if Player.getAccount('bank').money >= price then
        Player.removeAccountMoney('bank', price)

        -- 3. Save to database
        local coordsJson = json.encode({ x = data.x, y = data.y, z = data.z, h = data.h })

        local insertId = MySQL.insert.await(
            'INSERT INTO player_atms (citizenid, prop_model, coords, is_preplaced, fee_percentage) VALUES (?, ?, ?, ?, ?)',
            {
                citizenid,
                tostring(data.model), -- hash or name
                coordsJson,
                1,
                2.5 -- default starting fee
            }
        )

        -- 4. Tell client it was successful
        TriggerClientEvent('ox_lib:notify', src, {
            type = 'success',
            description =
            'Du hast diesen ATM erfolgreich gekauft!'
        })
        TriggerClientEvent('unicore_banking:client:atmPurchased', src, insertId)
    else
        TriggerClientEvent('ox_lib:notify', src,
            { type = 'error', description = 'Nicht genug Geld auf der Bank! (Preis: ' .. price .. ')' })
    end
end)

-- ============================================================================
-- [2] PLACE NEW ATM (From Item)
-- ============================================================================

RegisterNetEvent('unicore_banking:server:placeATM', function(model, coords)
    local src = source
    local Player = ESX.GetPlayerFromId(src)
    if not Player then return end

    local citizenid = Player.identifier

    -- 1. Check ATM Limit
    local count = MySQL.scalar.await('SELECT COUNT(*) FROM player_atms WHERE citizenid = ?', { citizenid })
    if count and count >= Config.ATMTycoon.MaxATMsPerPlayer then
        TriggerClientEvent('ox_lib:notify', src, { type = 'error', description = 'Du hast das ATM-Limit erreicht.' })
        return
    end

    -- 2. Remove Item (assuming ox_inventory)
    -- exports.ox_inventory:RemoveItem(src, 'atm_hardware_kit', 1)

    -- 3. Save to database
    local coordsJson = json.encode(coords)

    local insertId = MySQL.insert.await(
        'INSERT INTO player_atms (citizenid, prop_model, coords, is_preplaced, fee_percentage) VALUES (?, ?, ?, ?, ?)',
        {
            citizenid,
            model,
            coordsJson,
            0,
            2.5 -- default fee
        }
    )

    -- Spawn the entity server-side (OneSync) exactly like on startup
    local modelHash = GetHashKey(model)
    local entityId = CreateObjectNoOffset(modelHash, coords.x, coords.y, coords.z, true, true, false)

    if entityId and entityId ~= 0 then
        SetEntityHeading(entityId, coords.h)
        FreezeEntityPosition(entityId, true)

        local atmState = {
            id = insertId,
            owner = citizenid,
            cash = 0,
            fee = 2.5,
            isPreplaced = false,
            upgrades = {},
            shares = {}
        }

        Entity(entityId).state.atmData = atmState
    end
end)
